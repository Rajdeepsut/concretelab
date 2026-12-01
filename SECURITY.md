# Security policy

## Supported versions

ConcreteLab is currently at the `1.0.0` test stage. Only the most recent
prerelease build is supported for security reports.

| Version | Supported |
| --- | --- |
| 1.0.x test builds | Yes |
| Older builds | No |

## Reporting a vulnerability

Please **do not** open a public issue for a security problem.

Use GitHub's private vulnerability reporting flow:

<https://github.com/Rajdeepsut/concretelab/security/advisories/new>

Include:

- the affected version and Android version;
- a description of the issue and its impact;
- reproduction steps or a proof of concept;
- any suggested mitigation.

You should receive an acknowledgement through GitHub. Please allow reasonable
time for triage and a fix before public disclosure.

## Scope

ConcreteLab is an offline Android app. There is no backend, account system,
telemetry or network sync. Relevant areas include:

- local SQLite data handling and input parsing;
- PDF generation and the Android share/print bridge;
- Android manifest, exported components and file-provider configuration;
- dependency vulnerabilities in the Flutter/Android toolchain.

Design-calculation errors are engineering issues, not security
vulnerabilities. Report those through the normal bug template with the input
values and the expected standard clause.
