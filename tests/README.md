# OpenWrt RPC tests

Run on the agreed OpenWrt 25.12.4 fixture, using only an isolated `/tmp` copy of
the plugin and this harness. Do not replace live rpcd files for the baseline.

```sh
ucode /tmp/luci-caddy-ticket01/runtime.uc /tmp/luci-caddy-ticket01/luci.caddy
```

The baseline requires Caddy to be absent. It checks the public status response,
rejects an injected action, and verifies that all six valid lifecycle operations
report an unavailable service. It never installs or starts a service.

After the reviewed packages have been installed, run the read-only variant:

```sh
ucode /tmp/luci-caddy-ticket01/runtime.uc /tmp/luci-caddy-ticket01/luci.caddy installed
```

This verifies the installed executable's real version and Cloudflare module.
Actual procd start/stop/restart/reload/boot operations and authenticated LuCI ACL
checks require the separately authorized native installation fixture. Record
their results with the target version; syntax checks cannot replace them.

## Ticket02 configuration lifecycle (isolated real router)

Copy `config.uc`, `config-recovery.uc`, `config-concurrency.uc` and
`config-router.sh` into `/tmp/luci-caddy-ticket02/`; copy the installed-source
`config.uc` manager as `/tmp/luci-caddy-ticket02/config-manager.uc` and its
executable `caddy-command` into that same temporary directory. Then run:

```sh
sh /tmp/luci-caddy-ticket02/config-router.sh
```

This harness starts its own Caddy (admin22019, HTTP22080, HTTPS22443) and its own
uhttpd backend22081, all explicitly loopback only, then cleans up both processes.
It does not call installed service actions or replace installed files. HOME/XDG
and storage remain in `/tmp`. Internal CA `install_trust:false` and disabled
Caddy autosave prevent router trust-store/config changes. An expected `Killed`
line is the simulated power-cut window, not a test failure.

Coverage through the exported manager API: save/read without activation, stale
revision rejection, model validation, protected preview, real Caddy validation
of both ACME challenge configurations, real internal HTTPS proxy200, last-active
reload, rejected runtime validation, unavailable admin with explicit uncertain
outcome, recovery, cross-process concurrent save/apply rejection, and process
termination immediately after real load followed by public boot/reload recovery.
HTTP-01/TLS-ALPN-01 production configurations are only validated/provisioned:
**no public ACME issuance succeeds or is attempted by this fixture**.

`config-schema.uc` checks strict unknown-key rejection through public save/read
for top-level, settings and site properties, using a fresh temporary root.

`config-rpc.uc` additionally exercises the public plugin save/read/preview/apply
adapter using a temporary plugin copy whose manager loader is redirected to the
same `/tmp` module and a fresh `/tmp` state root. It never registers/replaces the
installed rpcd plugin. Its second argument is a unique timestamp identifier.
Installed ubus registration, native forms, APK upgrade and procd boot acceptance
remain the deployment fixture's responsibility; local tests cannot replace them.

## APK build boundary

`package-lifecycle.py` 在临时目录执行目标设备的实际 `rc.common` 和
`functions.sh`，仅重定向文件路径并以可观察的适配器替代 procd。将这两个
只读脚本保存到同一宿主目录后运行：

```sh
python3 tests/package-lifecycle.py /tmp/luci-caddy-upgrade-platform
```

覆盖首次安装不启动 / 不启用、升级前运行 / 停止与开机启用 / 禁用的独立
保留、停止状态无瞬时启动、运行状态替换前停服后恢复、用户显式启动及
残留标记处理。hook 来自包 Makefile；调用顺序依据 SDK 生成的 wrapper：
pre-upgrade → 文件替换 → default_postinst → custom postinst。
此测试不执行 APK 安装，不证明实际 APK 已包含这些 hook；须配合完整 SDK
构建、实际 APK 脚本检查及授权设备升级验收。不会操作已安装服务或配置。

Ticket05: copy `dns.uc`, `dns-rotation.uc`, `dns-rpc.uc`, `dns-router.sh`, the
manager `config.uc` and executable `caddy-command` into `/tmp/luci-caddy-ticket05`.
Run `ucode dns.uc config.uc <fresh-private-root> caddy-command` in that directory,
then `sh dns-router.sh`. The latter creates one short-lived loopback Caddy on
25019/25080/25443, disables certificate automation (not provider provision),
hot loads two private credential versions, rejects a malformed third version,
checks last-active reload, unchanged process PID, private file permissions and
absence of rejected-token daemon log leakage. The RPC test uses a temporary
plugin copy redirected to the same temporary manager and a fresh state root.
No installed plugin/service is changed. Public ACME issuance, Cloudflare token
acceptance/actual DNS mutations, renewal and native visual acceptance remain
explicitly deferred until final controlled public acceptance.

`tls-settings.uc` additionally exercises scoped default/credential writes after
the manual-source integration: both private sources survive, save responses
remain redacted, existing DNS sites retain their method, and manual mode refuses
both mutation methods. Run with the manager module and a fresh temporary root.

Run `python3 tests/build_test.py` on the host. It submits a changed upstream
artifact to the real build entry point and requires failure before SDK creation.
The success path uses the official SDK, not mocked make output:
`python3 scripts/build.py --cache <reviewed-download-cache> --work <new-dir> --output <new-dir>`.
The build itself checks real APK architecture/integrity, extracts the packaged
Caddy, compares it with the actual download checksum, and executes version/modules/build-info via
qemu-aarch64. See [build instructions](../scripts/README.md) for prerequisites,
provenance and the separate router-install/remote-Actions acceptance boundary.

Ticket04 manual source fixture: copy `tests/manual.uc`, `tests/manual-router.sh`,
manager `config.uc` and `caddy-command` to `/tmp/luci-caddy-ticket04/`, make the
command helper executable and run `sh /tmp/luci-caddy-ticket04/manual-router.sh`.
It uses real ucode/Caddy, only loopback24019/24080/24443, mode0700 private runtime
roots and HOME/XDG directories under `/tmp`, with CA trust installation disabled.
It exercises independent source persistence, write-editor/read-state redaction,
actual manual HTTP responses, real snippet header responses, invalid/unsafe
admin/storage rejection, and import/environment rejection. No public ACME or
installed service/config mutation is performed. LuCI and preview browser
interaction acceptance remains separate from these runtime tests.

## Ticket03 upstream groups and path boundary

`upstreams.uc` tests the public manager save/preview/apply seam with real ucode
and Caddy. Copy it, `upstreams-reload.uc`, `upstreams-router.sh`, manager config.uc
(as `manager.uc`) and executable caddy-command into `/tmp/luci-caddy-ticket03`.
Run `sh /tmp/luci-caddy-ticket03/upstreams-router.sh` for the standalone fixture:
loopback admin23019, HTTP23080, HTTPS23443, backends23081/23082. It verifies real
round-robin distribution, stripped prefix, exact wildcard boundary404, separate
domain routing, invalid-input retention and real alternate-policy validation.
Version1 requests are rejected without activation.

The optional `extended` fixture additionally needs controlled loopback backends:
create a one-day self-signed CA/server certificate with IP127.0.0.1 SAN; run
`python3 tests/upstreams-host.py serve <ca.pem> <key.pem>` on the host. Copy ONLY
the public ca.pem into the router fixture. Open SSH forwards
`-R 127.0.0.1:23083:127.0.0.1:23183 -R 127.0.0.1:23084:127.0.0.1:23184
-L 127.0.0.1:23444:127.0.0.1:23443`. Run the router script with `extended`, then
read `/tmp/luci-caddy-ticket03/current-root` and run
`python3 tests/upstreams-host.py client <root>` on the host. Finally touch
`/tmp/luci-caddy-ticket03/client-done`; the router script cleans its processes.
Stop the host fixture and cancel the SSH forwards. SSH client multiplexing may
retain forwards after the command exits; explicitly cancel the same forwards
with `ssh -O cancel ... router.home`.

Extended checks verify HTTPS upstream trust using process-only SSL_CERT_FILE
(no OS trust installation), TLS hostname mismatch502, Host behavior, query/path
preservation, actual WebSocket101 and bidirectional frames, and closure of an
open socket after a changed configuration reload. All storage/HOME/XDG remain
in `/tmp`; public ACME and external notifications are never attempted. Native
form visual/browser acceptance and public certificate issuance remain separate.

## Ticket07 multi-account Basic Auth

Copy `tests/basic-auth.uc`, `basic-auth-command`, `basic-auth-router.sh` and manager
`config.uc`/`caddy-command` to `/tmp/luci-caddy-ticket07/`. Make both command
helpers executable; run `sh /tmp/luci-caddy-ticket07/basic-auth-router.sh`.
The test helper adds controlled candidate-reload rejection and HTTP requests;
all hashing, adaptation, validation, real reload and HTTPS serving use actual
installed Caddy. Ports27019/27080/27443/27081 bind only loopback. HOME/XDG,
private profile revisions and internal CA storage stay under the fixture root;
CA trust installation and autosave are disabled.

Covers multiple global users, wrong/missing credentials401, valid200, unmatched
path404, an unauthenticated site, global dynamic updates across two domains,
independent stability, add/delete/retain accounts, advanced CLI-generated hash
input, save-only semantics, failed-load compensation and last-active reload,
authentication before terminating advanced snippets, manual-mode refusal,
username-only readback, no password/hash in preview/RPC, plaintext password
canary scans and private file permissions. It does not alter installed config,
RPC, services, firewall, DNS, trust, or exercise public ACME.

The original red test called the missing `basic_profile_save` manager operation
and failed on real ucode; the green test uses the same public manager boundary.
`basic-auth-rpc.uc` loads a temporary copy of the real rpcd plugin redirected
to this fixture manager/root, without registering or replacing the installed
plugin. It verifies mutation args, hash/save, stale revisions and private
readback through the actual RPC adapter. Installed LuCI/ubus/APK upgrade and
browser interaction remain separate integration acceptance steps. Standalone preview never hashes passwords and retains only
username metadata; its sensitive fields are discarded on simulated save.

## Ticket08 Authelia (controlled HTTP and actual login)

Copy `authelia.uc`, `authelia-update.uc`, `authelia-router.sh`, manager `config.uc`
and executable `caddy-command` into `/tmp/luci-caddy-ticket08/` on the agreed
router. Run `python3 tests/authelia-host.py` on the host (loopback19081 backend,
19082 controlled authorization), bridge SSH `-R 127.0.0.1:28081:127.0.0.1:19081
-R 127.0.0.1:28082:127.0.0.1:19082`, then run the router script. Real Caddy uses
only loopback admin28019/HTTP28080/HTTPS28443, internal CA without trust install,
private HOME/XDG/storage under a new0700 `/tmp` root, no autosave. Its trap stops
Caddy. The fixture checks original method/URI/body, 2xx-only continuation,
302/Location/401/403, absent identity headers, all four forged Remote-* fields,
path404, invalid URLs/portal loops, dynamic global updates/independent isolation,
affected-domain reporting before apply, and unreachable authorization502.

For **actual Authelia single-factor login**, copy `tests/fixtures/authelia/*`
into a fresh host `/tmp/luci-caddy-ticket08-host/`; they contain ONLY a public,
disposable test identity/password (`ticket08` / `Ticket08-Isolated-Only-2026`).
Never use these fixture secrets in a deployment. Start
`docker run --detach --name luci-caddy-ticket08-authelia --publish
127.0.0.1:19091:9091 --volume /tmp/luci-caddy-ticket08-host:/config
 authelia/authelia:4.39.28`. Replace only the ticket08 auth SSH reverse forward
with `-R 127.0.0.1:28082:127.0.0.1:19091`, add
`-L 127.0.0.1:18443:127.0.0.1:28443`, delete old `real-ready`/`real-done` markers,
and start the router script with `real`. After `real-ready`, run
`python3 tests/authelia-real-client.py`, then touch router `real-done`.
Stop/remove the disposable container and cancel the exact SSH forwards. A shared
SSH master can retain forwards even after its initiating command exits.

Actual service acceptance verifies portal200 without additional authentication,
anonymous302, invalid login401, a real single-factor session login/cookie,
protected200 and all four actual identity attributes overriding forged headers,
policy403 and outside404. It does **not** verify MFA, public DNS/TLS issuance,
external existing users/policies, production reachability or native LuCI visual
interaction. The controlled HTTP fixture is separately identified and never
substituted for actual Authelia login evidence.

Ticket06 stored certificate evidence: copy `certificates.uc`, executable
`certificate-command` and `certificate-log` from the manager directory plus
`tests/{certificate-inventory,certificate-events,certificate-edge,certificate-critical-san}.uc` and
`tests/certificates-router.sh` to `/tmp/luci-caddy-ticket06/` on the authorized
router. Run `sh /tmp/luci-caddy-ticket06/certificates-router.sh`. This generates
local short-cycle SAN fixtures only; no Caddy process or public ACME.
Tests cover leaf metadata, one-label wildcard coverage, expiration boundaries,
relative near-expiry, malformed PEM/symlinks/unsupported storage, source-derived
issuer failure→success, replay and credential-error privacy. The harness also
generates an empty-subject leaf with a critical SAN, matching Caddy's real
certificate format; it checks complete metadata and stored-valid site mapping.
`certificate-critical-san.uc` can additionally scan an isolated copy of the
public Caddy internal-CA CRT with its matching temporary active configuration
(default issuer `CN=Caddy Local Authority - ECC Intermediate`). Never copy its
private key or replace installed state. See
`CERTIFICATES.md` for bounded-window and local filesystem trust limitations.

## Ticket10 safe logs and diagnostics

Copy manager `diagnostics.uc` and executable `diagnostic-command` to
`/tmp/luci-caddy-ticket10/`, plus `tests/diagnostics-{logs,status,real-access}.uc`
and `tests/diagnostics-router.sh` retaining the tests subdirectory. Run the shell
fixture. It starts exactly one temporary Caddy bound only to127.0.0.1:30081,
with admin disabled, automatic HTTPS disabled, no trust changes, and private
HOME/XDG/output under that fixture; a trap stops it. Tests use real version,
modules, APK and listeners; distinguish uhttpd80/443 from Caddy's own listener;
check actual reachable/refused TCP, missing executable/helper/module evidence,
unsafe permissions, explicit-only configured-target probes, safe filters/empty
states/byte and line limits, actual access events with header/query canaries,
and unrecognized/secret-bearing fixture records. No public ACME or installed
service/config mutation occurs.

`diagnostics-access.uc <manager> <fresh-root> <caddy-command>` verifies public
save/preview plus real Caddy validation of optional access logs.
`diagnostics-syntax.uc <manager> <fresh-root> <caddy-command> <diagnostics-module>`
uses real bad Caddyfile syntax and verifies source line2, fixed error category,
private literal omission and a safe configuration-error log event.
`diagnostics-rpc.uc <plugin> <diagnostics-module> <fresh-root> <diagnostic-command>`
loads a temporary copy of the real RPC adapter, redirects only its diagnostic
module, and verifies the actual logd source, real runtime diagnostic evidence,
and rejection of arbitrary probe/action input. It never replaces installed RPC.
All roots must be fresh and private. Native installed APK/browser acceptance,
public reachability and ACME remain separate integration acceptance boundaries.

Ticket09: copy manager `notifications.uc`, `notification-worker.uc`,
`certificates.uc`, executable `certificate-command` and `webhook-command` to
`/tmp/luci-caddy-ticket09/`; copy `tests/notifications.uc` as
`notifications.uc.test`, plus `notification-evidence.uc`,
`notification-delivery.uc`, `notification-argv.uc`, `notification-rpc.uc`, `notifications-router.sh`.
Copy the current RPC `luci.caddy` plugin too; the `rpc` fixture rewrites only
its notification module constructor to use a private test root.
Run `sh /tmp/luci-caddy-ticket09/notifications-router.sh`, then the same command
with `evidence`, `threshold90`, `threshold1`, `worker` and `rpc`. These generate PEMs exclusively under `/tmp` and
never need a Caddy or LuCI process. The worker fixture executes the actual
continuous worker with a local fixture-options file and a short check interval.

`notification-worker-resources-router.sh MODULE_DIR TEST_DIR` runs the actual
worker for 128 accelerated rounds using private `/tmp` UCI and notification
state. Copy `notification-worker-resources.uc` into `TEST_DIR` and the production
manager modules into `MODULE_DIR`. It verifies fresh check timestamps and bounded
file descriptor/RSS growth after warmup, including the recursive UCI/certificate
closures. It never changes installed services or sends notifications.

For explicitly authorized controlled notifications, run
`python3 tests/webhook-receiver.py /tmp/luci-caddy-ticket09-received.jsonl` on
the host and establish only `ssh -N -R 29082:127.0.0.1:29082 router.home`.
Run the router fixture with `delivery ok`, `delivery redirect`, `delivery error`
and `delivery slow`; `delivery recover` additionally checks actual covering
PEM replacement delivery and recovery deduplication. Verify receiver records: exactly1/3/3/3 requests,
respectively, no `/canary` redirect request, stable IDs within each episode,
and only allowlisted payload fields. The slow fixture takes about24seconds
for three bounded8-second attempts with simulated clock backoff. During it,
`ucode /tmp/luci-caddy-ticket09/notification-argv.uc` verifies the real curl
argv excludes URL/query/header canaries without printing any argv. Shut down
the host receiver and explicitly cancel `ssh -O cancel -R 29082:127.0.0.1:29082
router.home` afterward; multiplexed forwarding can outlive the initiating SSH.
No arbitrary real notification target or public ACME endpoint is exercised.

## Ticket12 native language catalog

After a real SDK build, extract the **actual LuCI APK** using that SDK's
`apk extract --allow-untrusted --no-chown --destination <fresh-dir> <apk>`.
Copy its `usr/lib/lua/luci/i18n/caddy.zh-cn.lmo` and `tests/i18n.uc` into
`/tmp/luci-caddy-ticket12/i18n/` and `/tmp/luci-caddy-ticket12/` on the agreed
router. Then run:

```sh
ucode /tmp/luci-caddy-ticket12/i18n.uc /tmp/luci-caddy-ticket12/i18n
```

The public native LuCI runtime test loads only this temporary catalog and checks
literal Chinese navigation, TLS, authentication, Save/Apply and service labels.
It confirms an unknown key has no catalog override (native JavaScript `_()`
keeps the English msgid). No language/theme UCI, installed catalog, RPC or service
is changed. The SDK build also independently compiles the source PO and compares
it with the extracted package catalog. Direct host-tool compilation is an early
catalog check, **not** proof the final APK was built or installed. Browser
Bootstrap light/dark, mobile, keyboard, dirty/save controls and error feedback
still require real native browser acceptance; do not substitute the preview.

## Review regressions: redirects and global authentication impact

Run `bun test tests/apply-impact.test.js` from this repository. It executes the
shipped Configuration and TLS views with host adapters for RPC, UI and DOM.
It verifies pending application, explicit confirmation/cancellation, retry,
latest save/credential revision and affected domains. It needs no dependency
installation. This is an event-behavior check, not browser or visual acceptance.

For the authorized real-router boundary, copy `tests/redirects.uc`,
`tests/redirects-router.sh`, `tests/backend-hosts.uc` and `tests/config-schema.uc`
into `/tmp/luci-caddy-review-fixes/`, plus the real manager `config.uc` named
`config-manager.uc`. Run `sh /tmp/luci-caddy-review-fixes/redirects-router.sh`.
It uses the installed `/usr/bin/caddy` in one temporary process, loopback admin
32019, HTTP 32080 and HTTPS 32443. Both exact and wildcard Host headers include
the original HTTP port; assertions check 308, actual hostname, escaped path,
query and custom/default HTTPS port formatting. For default HTTPS 443 the
fixture changes only the listener back to 32443 before starting Caddy, keeping
system listeners untouched. Internal TLS and disabled certificate automation
avoid DNS credentials, external DNS, ACME and trust-store installation.

Run the public draft-save boundary tests with fresh private roots:

```sh
ucode /tmp/luci-caddy-review-fixes/backend-hosts.uc /tmp/luci-caddy-review-fixes/config-manager.uc /tmp/luci-caddy-review-fixes/hosts-fresh
ucode /tmp/luci-caddy-review-fixes/config-schema.uc /tmp/luci-caddy-review-fixes/config-manager.uc /tmp/luci-caddy-review-fixes/schema-fresh
```

They verify shared proxy/Authelia IPv6, DNS and IPv4 acceptance/rejection,
existing entry diagnostics, rejected-save revision retention and schema fields.
All fixture files stay under `/tmp`; no installed RPC or service is replaced.

## r11 site metadata, disabled sites and process metrics

`site-state.uc MANAGER ROOT COMMAND` runs at the manager public save/read/preview/apply seam with `disable_certificates:true`. Use `challenge-global-command` (real validate, reload no-op). It covers name/enabled persistence, legacy default-enabled, exclusion of disabled proxy/redirect/certificate/snippet/auth dependencies, reenable checks, all-disabled and empty configurations. Only isolated `/tmp` roots are permitted.

`process-metrics-test.uc MODULE ROOT` uses a known proc fixture for starttime and VmRSS; `process-metrics-router.sh FIXTURE` runs a short-lived Caddy at loopback25997, no ACME and no installed init action, then checks actual process metrics and cleans up. Place process-metrics.uc in FIXTURE first; do not run if the loopback port is occupied.

`bun test tests/apply-impact.test.js tests/service-controls.test.js` checks the shipped view save/apply seams, metadata and disabled flags, search/filter counts and protected preview clipboard export. These adapter tests do not replace native browser visual acceptance.

## Current UCI fields

`uci-fields.uc` verifies actual scalar/list options, direct CLI field edits,
canonical model round trips, native deltas, two savedirs, revert/commit,
private Basic/Cloudflare/webhook fields and desired service state.
Run each with a fresh `/tmp/<root>` and module directory.
`service-state.uc <service-state.uc module>` uses isolated service adapters
for all sixteen runtime/boot transitions and failed/unknown state cases.
`uci-store-router.sh` runs real Caddy on loopback to verify field application,
rollback and validation failure; it does not apply installed user configuration.

`tls-inline.uc <fresh-root> <module-directory>` checks atomic global/site
verification choices through the production UCI store, wildcard validation,
private snippet retention and stale edits. Frontend modal save/cancel/error and
certificate table/detail boundaries are exercised by `apply-impact.test.js`.

## Native LuCI menu/CGI regression

The target dispatcher reads menus with `json(open(path, 'r'))`, not
`json(readfile(path))`. On the observed target, r22's valid JSON ended exactly
at byte2048, followed by a newline; streaming parsing rejected it as trailing
garbage and silently omitted every Caddy menu node. Keep menu formatting in
LuCI's tab-indented style and validate with the actual target loader:

```sh
ucode menu-registration.uc /usr/share/luci/menu.d/luci-app-caddy.json /www/luci-static/resources
ucode luci-cgi-router.uc
```

Run only on the authorized installed test router; the second script uses
`/tmp/luci-caddy-environment`, creates a temporary authenticated session with
Caddy/base access groups, and makes local GET requests. It asserts HTTP200 and
the exact `ui.instantiateView()` target for the parent and all eight children,
including both TLS aliases. Cookie/HTML files are mode0600 and removed, and the
session is destroyed. It does not access passwords, apply configuration, invoke
service actions or operate a browser. Passing public static-resource hashes or
unauthenticated HTTP403 is insufficient to establish menu registration.

## Shared wildcard certificates (r35)

Copy `wildcard-certificates.uc`, `wildcard-certificates-router.sh`, production
`config.uc` and `uci-store.uc` into an isolated directory on the authorized router.
Run `sh wildcard-certificates-router.sh DIRECTORY`. This fixture uses the already
validated temporary official-latest executable at
`/tmp/luci-caddy-environment/latest-smoke-r34/caddy`; adjust that path to a reviewed
binary if running elsewhere. Requires ucode/UCI, curl, OpenSSL, local uhttpd on 80.

The fixture validates production DNS-01 JSON with a fake token without loading it,
and runs internal TLS only on loopback 38519/38580/38543. It verifies native UCI
staging/commit/revert, invalid/stale edit rejection, empty-list restoration, one-label
coverage, exact Host routing, identical wildcard SAN certificates for two sites,
proxy 200, unknown-host 404 and redirect 308. It never requests a public certificate,
changes installed services, configures trust, or modifies firewall/DNS.

## Single-file UCI storage (r36)

### Reusable middlewares

`bun test` covers the ordered reference selector, site inheritance opt-out, definition create/cancel/failure, referenced site-definition deletion blocking, read-only/manual state and Save & Apply revision flow. `middlewares-router.sh MODULE_DIR` runs `middlewares.uc` against the real UCI binding and Caddy on loopback ports 39019/39080/39443/39081. It checks catalog/reference session isolation and revert, missing/duplicate IDs, source redaction, failed-apply preservation, actual rewrite/header order and route-group isolation, global ordering persistence, independent global/site catalogs (including identical IDs), opt-out, terminal responses, authentication precedence and global headers on redirects/401. It uses a fixture internal CA, with no public issuance or trust installation.


## UCI-only configuration (r43)

`uci-only.uc MODULE_DIR TEMP_ROOT` uses real OpenWrt UCI to verify token and
Basic Auth saves, apply, session isolation, revert and boot recovery. Old JSON
files are ignored; old schema/model/session formats are rejected without mutation.
Only schema3 fixtures are supported; migration tests have been retired.

Standalone manager, notification and diagnostic fixtures import
`fixture-store.uc` alongside the test file. It is a test-only injected store with
deterministic revisions and private fixture persistence; it is never packaged.
When copying those tests to OpenWrt, also copy that helper to the same directory.
Actual UCI storage and session behavior are tested separately by uci-only,
uci-fields, uci-idempotent, uci-site-names, tls-inline and the middleware suite.
