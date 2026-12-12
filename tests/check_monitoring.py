#!/usr/bin/env python3
"""Check the provisioned panels against the shipped scrape jobs with promtool and PyYAML."""
import json
import subprocess
import tempfile
from pathlib import Path

import yaml

root = Path(__file__).resolve().parents[1]
config = root / 'prometheus/prometheus.yml'
subprocess.run(['promtool', 'check', 'config', config], check=True)
jobs = yaml.safe_load(config.read_text())['scrape_configs']
panels = {}
for name in ('stack-overview', 'control-plane', 'operations'):
    dashboard = json.loads((root / f'grafana/dashboards/ems-{name}.json').read_text())
    panels.update({p['title']: p for p in dashboard['panels']})

targets = [(j['job_name'], host) for j in jobs for group in j['static_configs'] for host in group['targets']]
probes = [target for target in targets if target[0].startswith('blackbox-')]
assert probes
assert panels['Blackbox Checks Passing']['fieldConfig']['defaults']['thresholds']['steps'][-1]['value'] == len(probes)


def scenario(down=None, failed=None):
    series = []
    for target in targets:
        labels = '{job="%s",instance="%s"}' % target
        series.append({'series': 'up' + labels, 'values': str(int(target != down))})
        if target in probes and target != down:
            series.append({'series': 'probe_success' + labels, 'values': str(int(target != failed))})

    missing = int(down in probes) + int(failed is not None)
    expected = {
        'Down Scrape Targets': int(down is not None),
        'Probe Failures': missing,
        'Blackbox Checks Passing': len(probes) - missing,
    }
    for scheme in ('http', 'https'):
        name = f'Internal {scheme.upper()} Checks Passing'
        count = sum(t[0] == 'blackbox-' + scheme for t in probes)
        assert panels[name]['fieldConfig']['defaults']['thresholds']['steps'][-1]['value'] == count
        expected[name] = sum(t[0] == 'blackbox-' + scheme and t not in (down, failed) for t in probes)

    return {'input_series': series, 'promql_expr_test': [
        {'expr': panels[name]['targets'][0]['expr'], 'eval_time': '0m',
         'exp_samples': [{'labels': '{}', 'value': value}]} for name, value in expected.items()
    ]}


tests = [scenario()] + [scenario(down=t) for t in targets] + [scenario(failed=t) for t in probes]
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'test.yml'
    path.write_text(yaml.safe_dump({'tests': tests}))
    subprocess.run(['promtool', 'test', 'rules', path], check=True)
print(f'{len(tests)} cases passed for {len(targets)} targets and {len(probes)} probes.')
