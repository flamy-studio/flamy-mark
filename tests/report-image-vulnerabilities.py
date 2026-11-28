# SPDX-License-Identifier: MPL-2.0
"""Print all Trivy findings with their target paths; gate High/Critical."""
import collections
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
blocked = False
for service in ('app', 'redis', 'nginx'):
    report = json.loads((root / f'{service}.json').read_text(encoding='utf-8'))
    results = report.get('Results') or []
    if not any(r.get('Class') == 'os-pkgs' for r in results):
        raise SystemExit(f'{service}: missing OS package scan result')
    counts = collections.Counter()
    print(f'::group::Trivy findings: {service}')
    for result in results:
        target = result['Target']
        for vuln in result.get('Vulnerabilities') or []:
            severity = vuln['Severity'].upper()
            counts[severity] += 1
            location = vuln.get("PkgPath") or target
            print(f'{service} | {location} | {severity} | {vuln["VulnerabilityID"]} | '
                  f'{vuln["PkgName"]}@{vuln["InstalledVersion"]} | '
                  f'fixed: {vuln.get("FixedVersion") or "not reported"}')
    summary = ', '.join(f'{s}: {counts[s]}' for s in ('UNKNOWN', 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL'))
    print(f'{service} Total: {sum(counts.values())} ({summary})')
    print('::endgroup::')
    blocked |= bool(counts['HIGH'] or counts['CRITICAL'])
if blocked:
    raise SystemExit('Container security gate failed: High/Critical findings remain')
print('Container security gate PASS: no High/Critical findings')
