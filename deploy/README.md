# DWA virtual host

This repository owns the Nginx templates and host-side deployment script. Deployment is orchestrated from `korzec/vhost`, which pins this repository to a commit and runs the reviewed deployment script from that revision. The site serves `psychogra.pl` and `www.psychogra.pl` with the same configuration, retains `psychogra.w.korzec-it.pl` as an alias, and requests one certificate covering all three names. Private keys never enter this repository.

## One-time operator preparation

1. Configure the GitHub Actions `dwa` environment in `korzec/vhost` for trusted `main` only and require approval. Set `SERVER_HOST`, `SERVER_USER` and `SERVER_SSH_PORT` as environment variables. Add the deployment private key and independently verified host key as environment secrets `SERVER_SSH_PRIVATE_KEY` and `SERVER_SSH_KNOWN_HOSTS`.
2. On DWA, create `/projects/dwa-vhosts/psychogra/deploy` writable by the trusted deployment account only. Review `deploy/dwa-vhost.sudoers`, set the account to match the deployment account if different, and install the project-specific drop-in as root, validating with `visudo` before and after the install. Update that drop-in whenever the allowed Certbot domain list changes. Only trusted deployment maintainers may write the staging directory; Nginx loads the staged configuration as root.
3. Keep existing Certbot renewals and the ACME webroot intact. The site's GitHub Pages workflow remains independent. All three hostnames must resolve to DWA for ACME validation; the HTTPS checks verify each after deployment.
4. First verify the old Terminy pipeline is no longer writing this host, then dispatch **Deploy virtual host** from `main` in `korzec/vhost`. Do not run another controller for this host concurrently. Verify HTTP(S), certificate coverage and host contents. If the run fails after replacing the vhost, the host script restores the previous file and reloads Nginx; keep the prior Terminy deployment available until cutover is validated.

Do not switch the old deploy workflow back on while this controller is active. The old host files and live vhosts are not removed by these repository changes.
