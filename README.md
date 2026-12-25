<h1><img src="docs/banner.svg" alt="Everflare" width="100%"></h1>

**English** | [Tiếng Việt](README.vi.md)

An EverShop store for Vietnam that runs on Cloudflare Workers.

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/everflareapp/everflare)

Sell products and subscription plans, take payments with VietQR, payOS, VNPay, MoMo and ZaloPay, issue e-invoices, send Telegram and Zalo notifications, automate work with workflows, and use an AI assistant.

## Before you click

1. **A Cloudflare account on the Workers Paid plan**, with R2 turned on. The code is larger than the free plan allows.
2. **A Postgres database.** Create one at [neon.com](https://neon.com), choose the **Singapore** region, click **Connect** and copy the `postgresql://...` line.
3. **A GitHub or GitLab account.** Cloudflare copies this code into a repository of your own.

## Click the button, then fill in three fields

| Field | What to enter |
| --- | --- |
| `DATABASE_URL` | The `postgresql://...` line you copied |
| `ADMIN_EMAIL` | The email you will use to sign in to the admin |
| `ADMIN_PASSWORD` | At least 12 characters |

Leave the rest as it is. With `SAMPLE_DATA` set to `yes`, a new store starts with sample products to look around; change it to `no` for an empty store. The build takes about 3 to 6 minutes. When it finishes, open the `...workers.dev` address Cloudflare gives you. The first visit creates the database tables; then go to `/admin` to sign in. If a field is wrong, the page tells you which one and where to fix it.

Enter payment gateway, SMTP, Telegram and other keys in the admin, under Settings.

## Afterwards

- **Your own domain:** in the Worker, open Settings, Domains & Routes and add a Custom Domain. Emails and payment gateways use that domain from the first customer visit. Then set `workers_dev` to `false` in `wrangler.jsonc` to close the old address.
- **Updates:** push changes to your repository and Cloudflare builds and deploys them. The Worker updates the tables itself, so back up the database before moving to a new version.
- **Database outside Singapore:** change `placement.region` in `wrangler.jsonc` to the same region.
- **Before you start selling:** read the "Trước khi mở bán" section of [worker/README.md](worker/README.md) (in Vietnamese).

## Run it on your computer

```sh
docker compose up -d
```

Open http://localhost:3000. See [extensions/vn-saas/README.md](extensions/vn-saas/README.md) (in Vietnamese).

## Use the image from Docker Hub

The published image has the store and the full admin, without the demo stores, demo pages or the landing page.

```sh
export APP_IMAGE=<docker-hub-user>/everflare:latest
docker compose pull app && docker compose up -d --no-build
```

Do not use `COMPOSE_PROFILES=mock` with it: the fake Xinvoice is not in this image.

`.github/workflows/docker.yml` builds, tests and publishes it for Intel/AMD and ARM:

| Event | Published tags |
| --- | --- |
| Pull request | none, only build and test |
| Push to `main` | `edge`, `sha-<commit>` |
| Tag `v1.2.3` | `1.2.3`, `1.2`, `latest`, `sha-<commit>` |

To turn publishing on, open Settings, Secrets and variables, Actions in the GitHub repository and add the variable `DOCKERHUB_USERNAME` and the secret `DOCKERHUB_TOKEN` (a Docker Hub access token with Read & Write). Run the same checks on your computer with `docker/vn-saas/check.sh <image>`.

## The Everflare landing page

The code is in `landing/`. To make it the home page, set `HOME_PAGE=everflare`: with Docker, put it in `.env` and run `docker compose up -d --build`; on Cloudflare, add the variable in the Worker under Settings, Variables. Deployments made with `worker/deploy.mjs` (the `Deploy ban thu` and `Deploy ban that` files) read it from `.env`. Leave it empty and the home page is the store.

## License

GPL-3.0, following [EverShop](https://github.com/evershopcommerce/evershop). See [LICENSE](LICENSE).

Everflare is an independent project based on EverShop 2.4.0, with modifications. It is not affiliated with or endorsed by EverShop or Cloudflare. Their names and logos belong to their respective owners.
