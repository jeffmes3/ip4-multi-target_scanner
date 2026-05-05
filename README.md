# IPv4 Multi-Target Scanner

An interactive Bash utility for finding IPv4 addresses inside selected files and folders.

The tool is useful for security reviews, internal audits, configuration reviews, and penetration testing support where you need to identify IP addresses referenced in source code, logs, configuration files, backups, and deployment artifacts.

> Only scan files and folders you are authorized to review.

## Features

- Interactive menu-driven workflow
- Add multiple files and folders before scanning
- Shows selected targets before running
- Recursively scans folders
- Extracts valid-looking IPv4 addresses
- Saves results to both TXT and CSV
- Includes file path, line number, IP address, IP type, and target type
- Classifies common IP ranges:
  - Private
  - Public/External
  - Loopback
  - Link-local
  - Multicast
  - Reserved
  - Broadcast
- Skips common noisy folders such as `.git`, `node_modules`, `venv`, `dist`, and `build`

## Example Use Cases

- Find hardcoded internal IP addresses in source code
- Review application configuration files
- Identify internal network references in logs
- Support security assessments and infrastructure discovery
- Generate CSV evidence for audit reports

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       └── shellcheck.yml
├── examples/
│   ├── sample_results.csv
│   └── sample_results.txt
├── scripts/
│   └── multi_ip_finder.sh
├── .editorconfig
├── .gitignore
├── CHANGELOG.md
├── CODE_OF_CONDUCT.md
├── CONTRIBUTING.md
├── DISCLAIMER.md
├── LICENSE
├── README.md
└── SECURITY.md
```

## Requirements

The script requires:

- Bash
- find
- mktemp
- perl
- sort
- wc

On Kali, Debian, or Ubuntu, these are usually already available. If needed:

```bash
sudo apt update
sudo apt install bash findutils perl coreutils
```

## Installation

Clone the repository:

```bash
git clone https://github.com/YOUR-USERNAME/ipv4-multi-target-scanner.git
cd ipv4-multi-target-scanner
```

Make the script executable:

```bash
chmod +x scripts/multi_ip_finder.sh
```

Run it:

```bash
./scripts/multi_ip_finder.sh
```

## Usage

Run interactively:

```bash
./scripts/multi_ip_finder.sh
```

Save reports into a custom output directory:

```bash
./scripts/multi_ip_finder.sh --output-dir reports
```

Show help:

```bash
./scripts/multi_ip_finder.sh --help
```

Show version:

```bash
./scripts/multi_ip_finder.sh --version
```

## Interactive Workflow

Example:

```text
==============================
 IPv4 Multi-Target Scanner
==============================
Only scan files and folders you are authorized to review.

1) Add a file
2) Add a folder
3) Show selected targets
4) Start scan
5) Exit
```

After adding a target, the script displays the selected files and folders and asks whether you want to add more or run the scan.

## Output

The script creates two report files:

```text
reports/ip_scan_results_YYYYMMDD_HHMMSS.txt
reports/ip_scan_results_YYYYMMDD_HHMMSS.csv
```

### TXT Output Example

```text
IPv4 Scan Results
Generated: Tue May 5 12:30:00 BST 2026
Output TXT: reports/ip_scan_results_20260505_123000.txt
Output CSV: reports/ip_scan_results_20260505_123000.csv
Total unique results: 3
========================================

/home/kali/project/config.env:4:192.168.1.20 [Private] (Folder)
/home/kali/project/app.log:91:127.0.0.1 [Loopback] (Folder)
/home/kali/project/readme.txt:7:8.8.8.8 [Public/External] (Folder)
```

### CSV Output Example

```csv
"file_path","line_number","ip_address","ip_type","target_type"
"/home/kali/project/config.env","4","192.168.1.20","Private","Folder"
"/home/kali/project/app.log","91","127.0.0.1","Loopback","Folder"
"/home/kali/project/readme.txt","7","8.8.8.8","Public/External","Folder"
```

## IP Classification

| Type | Example |
|---|---|
| Private | `10.0.0.5`, `172.16.1.10`, `192.168.1.20` |
| Loopback | `127.0.0.1` |
| Link-local | `169.254.1.10` |
| Multicast | `224.0.0.1` |
| Broadcast | `255.255.255.255` |
| Reserved | `0.0.0.0` |
| Public/External | `8.8.8.8` |

## Notes

This tool extracts IPv4 addresses from local files. It does not:

- Scan remote hosts
- Connect to discovered IP addresses
- Test services
- Exploit vulnerabilities
- Validate whether an IP is currently reachable

It is designed for local file review and evidence collection.

## Development

Run Bash syntax validation:

```bash
bash -n scripts/multi_ip_finder.sh
```

Run ShellCheck locally:

```bash
shellcheck scripts/multi_ip_finder.sh
```

Install ShellCheck on Debian, Ubuntu, or Kali:

```bash
sudo apt install shellcheck
```

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Security

Please see [SECURITY.md](SECURITY.md) for responsible disclosure guidance.

## Disclaimer

This project is intended for authorized security testing, auditing, and defensive review only. See [DISCLAIMER.md](DISCLAIMER.md).

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
