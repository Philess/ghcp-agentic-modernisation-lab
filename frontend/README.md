# Order Service Frontend

A React 18 and Vite 5 workspace for viewing and creating orders, updating their status, and looking up customer totals. Search, filtering, sorting, and summary metrics run in the browser.

## Run locally

Use Node.js 18+ and npm. Run these commands from the directory containing `package.json`:

```sh
npm ci
npm run dev
```

Open [http://localhost:5173](http://localhost:5173). Vite proxies `/api` requests to an Order Service backend at `http://localhost:8080` by default. To use a different backend, set `ORDER_API_URL` in the shell that starts Vite or in a local `.env.local` file:

```dotenv
ORDER_API_URL=http://localhost:8081
```

Restart Vite after changing the value. A reachable backend is required to load or update orders, but not to build or test the frontend.

## Test and build

```sh
npm test
npm run build
```

For deployment, serve the contents of `dist/` and route `/api` on the same origin to the backend. The Vite proxy is not part of the production bundle.
