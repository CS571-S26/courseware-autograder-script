# courseware-autograder-script

For runtime use with `ctnelson1997/cs571-playwright`. It is expected that `ctnelson1997/cs571-playwright` has playwright and its dependencies pre-installed at `/cs571/.playwright`. It is expected that this container will have three mounts...
- `/cs571/script.sh` — this runner script
- `/cs571/src` — student/source files (HTML/CSS/JS or a React/Vite project)
- `/cs571/test` — Playwright tests (JS)

## Run Modes

This script receives a command argument of `HTML` or `REACT`.

- `HTML`: Serves `/cs571/src` as static files on port 5173 using `http-server`.
- `REACT`: Runs `npm i` and `npm run dev` inside `/cs571/src` and expects the dev server to listen on port 5173.
  - Example (PowerShell):

## Exports
What the container exports to tests...
- `CS571_BASE_URL` — the base URL of the server the tests should target (e.g. http://127.0.0.1:5173).

How tests should use this...
- In your Playwright tests, navigate to the site using `process.env.CS571_BASE_URL` (Node). For example:

```js
await page.goto(process.env.CS571_BASE_URL || 'http://127.0.0.1:5173')
```
