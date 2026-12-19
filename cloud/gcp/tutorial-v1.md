# Give Prodman read-only access

## Choose the project

Prodman reads this project with a custom role and a service account that it signs in to with Workload Identity
Federation: no key is created or stored. The script (manifest v1) is <walkthrough-editor-open-file filePath="cloud/gcp/setup-v1.sh">cloud/gcp/setup-v1.sh</walkthrough-editor-open-file>.

Choose the project to connect:

<walkthrough-project-setup></walkthrough-project-setup>

Click **Next**.

## Run the setup script

Click the **Copy to Cloud Shell** button on the command to paste it into the terminal, then press **Enter**.
If Cloud Shell asks you to authorize, click **Authorize**. If the script stops with *gcloud has no active account*,
Cloud Shell is not authorised yet: run `gcloud auth login` (or click **Authorize** when it asks), then run the command again.

```sh
bash cloud/gcp/setup-v1.sh --project "<walkthrough-project-id/>"
```

It takes about a minute. Running it again is safe: it updates what is already there. If Google Cloud does not allow a
permission in the custom role, the script leaves it out and names it at the end: the checks that need it show **needs permission** in Prodman.

## Copy the result into Prodman

The script ends with the lines to give Prodman, starting with **Done.** Select them in the terminal (from **Done.** to
**Manifest version**) and copy them (Ctrl+Shift+C, or Cmd+C on a Mac).

In Prodman, paste them into **Paste what the script printed** and click **Save**. Prodman checks the connection
within a minute and the account turns green.

<walkthrough-conclusion-trophy></walkthrough-conclusion-trophy>

<!-- Generated from shared/utils/cloudManifest.ts by `npm run cloud:templates`: do not edit. -->
<!-- Copyright 2026 Mike Warriner. Licensed under the Apache License, Version 2.0 — see https://www.apache.org/licenses/LICENSE-2.0 (SPDX-License-Identifier: Apache-2.0). -->
