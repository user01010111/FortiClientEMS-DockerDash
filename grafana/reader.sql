\set ON_ERROR_STOP on
-- Review against the installed EMS schema. The grafana_reader login must exist.
-- Site filters in dashboards do not restrict which rows the login can read.
\connect fcm
BEGIN;
GRANT CONNECT ON DATABASE fcm TO grafana_reader;
GRANT USAGE ON SCHEMA public TO grafana_reader;
GRANT SELECT (name, display_name, disabled, inactive, last_active_time, role_uid) ON public.admin_user TO grafana_reader;
GRANT SELECT (login_time, login_name, login_ip, successful, login_domain) ON public.admin_user_login_attempts TO grafana_reader;
GRANT SELECT (created, most_recent, message, count) ON public.ems_alerts TO grafana_reader;
GRANT SELECT (version, comparable_version, fixes_critical_vulns, upgrade_from, platforms) ON public.ems_upgrade_config TO grafana_reader;
GRANT SELECT (id, name) ON public.license_version TO grafana_reader;
GRANT SELECT (auto_hotfix_enabled) ON public.system_settings_v2 TO grafana_reader;
GRANT SELECT (hotfix_scheduled_date, hotfix_available, is_auto) ON public.hotfix_info TO grafana_reader;
COMMIT;

\connect fcm_default
BEGIN;
GRANT CONNECT ON DATABASE fcm_default TO grafana_reader;
GRANT USAGE ON SCHEMA public TO grafana_reader;
GRANT SELECT (vdom_id, id, name, os_type, os_version, ip_addr, created_at) ON public.devices TO grafana_reader;
GRANT SELECT (vdom_id, id, devices_id, online, quarantined, av_running, fct_version_major_minor_patch, comparable_fct_version, last_seen) ON public.forticlients TO grafana_reader;
GRANT SELECT (vdom_id, id, client_id, policy_id, user_service, last_seen, av_protected, token_id, is_latest_user_for_fct) ON public.forticlients_users TO grafana_reader;
GRANT SELECT (vdom_id, id, name, enabled) ON public.endpoint_policies TO grafana_reader;
GRANT SELECT (vdom_id, client_user_id, serial, cert_update_time, mdm_deploy_status, mdm_last_deploy) ON public.endpoint_ztna_cert_status TO grafana_reader;
GRANT SELECT (vdom_id, client_id, tag_id, is_assigned) ON public.fct_tags TO grafana_reader;
GRANT SELECT (vdom_id, id, name) ON public.tags TO grafana_reader;
GRANT SELECT (vdom_id, client_user_id, vulnerability_id, patch_status) ON public.client_vulnerabilities TO grafana_reader;
GRANT SELECT (vdom_id, vid, severity, cve_list, title, cvss, release_date) ON public.vuln_details TO grafana_reader;
GRANT SELECT (vdom_id, id, severity) ON public.vuln_severity TO grafana_reader;
GRANT SELECT (vdom_id, time) ON public.av_scan_history TO grafana_reader;
GRANT SELECT (vdom_id, insert_time, type, name, source, message) ON public.events TO grafana_reader;
GRANT SELECT (vdom_id, id, type) ON public.event_types TO grafana_reader;
GRANT SELECT (vdom_id, software_id, client_user_id, install_date) ON public.client_software TO grafana_reader;
GRANT SELECT (vdom_id, id, name, version, vendor, created_date, blocked, last_used, sessions_last_30_days, governance_status, source, first_detected) ON public.software TO grafana_reader;
GRANT SELECT (vdom_id) ON public.sw_inventory_jobs TO grafana_reader;
GRANT SELECT (vdom_id, software_id) ON public.software_app_control_blocked TO grafana_reader;
GRANT SELECT (vdom_id, id, name) ON public.software_category TO grafana_reader;
GRANT SELECT (vdom_id, category_id, software_id) ON public.software_software_category TO grafana_reader;
GRANT SELECT (vdom_id, is_healthy, upgrade_status) ON public.dlp_agent TO grafana_reader;
GRANT SELECT (vdom_id, enabled) ON public.dlp_agent_config TO grafana_reader;
GRANT SELECT (vdom_id, region, error, api_token_expiry) ON public.dlp_connector TO grafana_reader;
GRANT SELECT (vdom_id) ON public.dlp_packages TO grafana_reader;
GRANT SELECT (vdom_id, client_id, upgrade_version) ON public.dlp_fct_label TO grafana_reader;
COMMIT;
