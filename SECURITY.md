# Security Policy

## Supported Versions

Only the latest major release of **Shattered4D** is actively supported with security and stability updates.

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

If you discover a security vulnerability (such as a buffer overflow in geometry parsing, shader compilation crash, or unsafe memory handling), please **do not** open a public GitHub Issue.

Instead, report it privately using one of the following methods:
1. **GitHub Private Vulnerability Reporting:** Go to the **Security** tab of this repository and click **"Report a vulnerability"**.
2. **Direct Contact:** Reach out directly to the maintainer via the contact details listed on their GitHub profile.

### What to Include
* A clear description of the issue and its potential impact.
* Steps to reproduce the issue (including macOS version, architecture `x86_64` or `arm64`, and any modified shader or geometry inputs).
* Any relevant crash logs or `lldb` backtraces.

You can expect an initial response within **48–72 hours**. Once verified, a patch will be prepared and released as a minor/patch update.
