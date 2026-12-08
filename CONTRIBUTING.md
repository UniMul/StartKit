# Contributing

Thanks for contributing to StartKit.

## Principles

- Keep the core small
- Prefer isolated modules
- Avoid hidden side effects
- Respect module/profile contracts
- Do not introduce risky uninstall behavior into core

## Tests

Run the regression tests before opening a pull request:

```bash
bash tests/run.sh
```

The tests run the CLI in a temporary copy of the repository with stub package managers, so nothing is installed on your machine. On macOS, `/bin/bash tests/run.sh` checks compatibility with the default bash 3.2.
