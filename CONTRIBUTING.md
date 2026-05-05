# Contributing

Thank you for your interest in contributing.

## How to Contribute

1. Fork the repository.
2. Create a feature branch.
3. Make your changes.
4. Test your changes.
5. Open a pull request with a clear description.

## Local Checks

Before opening a pull request, run:

```bash
bash -n scripts/multi_ip_finder.sh
shellcheck scripts/multi_ip_finder.sh
```

## Pull Request Guidelines

Please include:

- What changed
- Why the change is useful
- How you tested it
- Any limitations or known issues

## Code Style

For Bash scripts:

- Use clear function names
- Quote variables
- Prefer `[[ ... ]]` over `[ ... ]`
- Avoid unnecessary external commands
- Keep user prompts clear
- Avoid destructive actions by default

## Security-Sensitive Contributions

This project is designed for local file review and defensive auditing. Contributions that add offensive behavior, unauthorized scanning, exploitation, credential theft, or evasion functionality will not be accepted.
