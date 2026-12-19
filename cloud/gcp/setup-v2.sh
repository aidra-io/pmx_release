#!/usr/bin/env bash
# Prodman read-only access to Google Cloud (manifest v2). Generated from shared/utils/cloudManifest.ts by `npm run cloud:templates`: do not edit.
# Copyright 2026 Mike Warriner. Licensed under the Apache License, Version 2.0 — see https://www.apache.org/licenses/LICENSE-2.0 (SPDX-License-Identifier: Apache-2.0).
#
# Run it in Cloud Shell (or anywhere gcloud is signed in as a project owner):
#   bash setup-v2.sh --project my-project
# It creates (or updates) the custom role prodmanReader with exactly the permissions Prodman reads with, a service account
# prodman-reader bound to it, and Workload Identity Federation that lets Prodman's AWS role act as that service account,
# so no key is stored anywhere. --key creates a JSON key instead (the older way). Running it again updates the role.
# A permission Google Cloud does not allow in a custom role at that level is left out and named at the end.
# It enables only the APIs its sign-in and the role need (IAM, IAM Credentials, STS, Resource Manager), never those of
# the services Prodman reads: where Cloud Run, Compute Engine, Cloud SQL or GKE is off, Prodman takes it as not in use.
#
# Options:
#   --project ID          the project (default: the one selected in Cloud Shell); the service account and the federation live here
#   --folder ID --org ID  bind the role on a folder instead (the custom role is created in the organisation, with the organisation reads)
#   --aws-principal ARN   Prodman's AWS role (default: the hosted Prodman, arn:aws:iam::554857939239:role/prodData007C6C9D-westonparkroleA2DEC5AA-Lxlcrca3xWcL)
#   --key                 create a service account key instead of the federation
set -euo pipefail
# never wait for an answer: a gcloud question takes its default (the script is meant to run unattended)
export CLOUDSDK_CORE_DISABLE_PROMPTS=1

MANIFEST_VERSION=2
ROLE_ID=prodmanReader
SA_ID=prodman-reader
POOL_ID=prodman
PROVIDER_ID=aws-prodman
AWS_PRINCIPAL=arn:aws:iam::554857939239:role/prodData007C6C9D-westonparkroleA2DEC5AA-Lxlcrca3xWcL
PROJECT=""
FOLDER=""
ORG=""
MODE=wif
# the permissions of the role in a project (or in the organisation)
PERMISSIONS=(
  run.services.list
  run.services.get
  run.revisions.list
  run.jobs.list
  run.executions.list
  run.locations.list
  container.clusters.list
  compute.firewalls.list
  compute.instances.list
  compute.sslPolicies.list
  compute.targetHttpsProxies.list
  compute.targetSslProxies.list
  storage.buckets.list
  storage.buckets.getIamPolicy
  cloudsql.instances.list
  cloudsql.instances.get
  cloudsql.backupRuns.list
  compute.forwardingRules.list
  compute.globalForwardingRules.list
  compute.targetHttpProxies.list
  compute.regionTargetHttpsProxies.list
  compute.urlMaps.list
  compute.regionUrlMaps.list
  compute.backendServices.list
  compute.backendServices.get
  compute.regionBackendServices.list
  compute.regionBackendServices.get
  compute.healthChecks.list
  compute.regionHealthChecks.list
  compute.networkEndpointGroups.list
  compute.sslCertificates.list
  compute.regionSslCertificates.list
  iam.roles.get
  resourcemanager.projects.get
  resourcemanager.projects.getIamPolicy
  serviceusage.services.list
  orgpolicy.policy.get
  compute.projects.get
  essentialcontacts.contacts.list
  storage.hmacKeys.list
  compute.disks.list
  compute.snapshots.list
  compute.snapshots.getIamPolicy
  compute.images.list
  compute.images.getIamPolicy
  compute.backendBuckets.list
  iam.serviceAccounts.list
  iam.serviceAccountKeys.list
  iam.serviceAccounts.getIamPolicy
  iam.roles.list
  iam.googleapis.com/workloadIdentityPools.list
  iam.googleapis.com/workloadIdentityPoolProviders.list
  apikeys.keys.list
  policyanalyzer.serviceAccountLastAuthenticationActivities.query
  policyanalyzer.serviceAccountKeyLastAuthenticationActivities.query
  recommender.iamPolicyRecommendations.list
  recommender.iamPolicyInsights.list
  orgpolicy.policies.list
  compute.networks.list
  compute.subnetworks.list
  compute.routes.list
  compute.routers.list
  compute.addresses.list
  compute.globalAddresses.list
  compute.vpnTunnels.list
  compute.serviceAttachments.list
  compute.firewallPolicies.list
  compute.securityPolicies.list
  dns.managedZones.list
  dns.resourceRecordSets.list
  dns.policies.list
  run.services.getIamPolicy
  artifactregistry.repositories.list
  artifactregistry.repositories.getIamPolicy
  cloudfunctions.functions.list
  cloudfunctions.functions.getIamPolicy
  serviceusage.services.get
  bigquery.datasets.get
  redis.instances.list
  pubsub.topics.list
  pubsub.topics.getIamPolicy
  pubsub.subscriptions.list
  secretmanager.secrets.list
  secretmanager.secrets.getIamPolicy
  cloudkms.locations.list
  cloudkms.keyRings.list
  cloudkms.cryptoKeys.list
  cloudkms.cryptoKeys.getIamPolicy
  cloudkms.keyRings.getIamPolicy
  logging.sinks.list
  logging.logMetrics.list
  logging.buckets.list
  logging.exclusions.list
  monitoring.alertPolicies.list
  monitoring.notificationChannels.list
  securitycenter.findings.list
)
# only on an organisation or a folder: a role made in a project cannot hold them (added with --folder … --org …)
ORG_PERMISSIONS=(
  resourcemanager.organizations.get
  resourcemanager.organizations.getIamPolicy
  resourcemanager.folders.list
  resourcemanager.folders.getIamPolicy
)

while [ $# -gt 0 ]; do
  case "$1" in
    --project|--folder|--org|--aws-principal)
      OPT="$1"; VALUE="${2:-}"; if [ $# -gt 1 ]; then shift 2; else shift; fi
      case "$OPT" in --project) PROJECT="$VALUE" ;; --folder) FOLDER="$VALUE" ;; --org) ORG="$VALUE" ;; *) AWS_PRINCIPAL="$VALUE" ;; esac ;;
    --project=*) PROJECT="${1#*=}"; shift ;;
    --key) MODE=key; shift ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
command -v gcloud >/dev/null 2>&1 || { echo "gcloud is not installed here: run this in Cloud Shell, or install the Google Cloud CLI" >&2; exit 2; }
if [ -z "$(gcloud auth list --filter=status:ACTIVE --format='value(account)' 2>/dev/null || true)" ]; then
  echo "gcloud has no active account: authorise Cloud Shell (click Authorize when it asks) or run: gcloud auth login, then run this script again." >&2
  exit 2
fi
[ -n "$PROJECT" ] || PROJECT=$(gcloud config get-value project 2>/dev/null || true)
[ -n "$PROJECT" ] || PROJECT="${DEVSHELL_PROJECT_ID:-}"
[ -n "$PROJECT" ] || { echo "No project: pass --project ID, or select one first with: gcloud config set project ID" >&2; exit 2; }
if [ -z "$AWS_PRINCIPAL" ]; then echo "--aws-principal needs an ARN" >&2; exit 2; fi
if [ -n "$FOLDER" ] && [ -z "$ORG" ]; then echo "--folder needs --org (custom roles live in a project or an organisation)" >&2; exit 2; fi

AWS_ACCOUNT=$(echo "$AWS_PRINCIPAL" | cut -d: -f5)
AWS_ROLE=${AWS_PRINCIPAL##*/}
SA="${SA_ID}@${PROJECT}.iam.gserviceaccount.com"
DESCRIPTION="Prodman read-only access (manifest v${MANIFEST_VERSION})"

echo "Enabling the APIs Prodman signs in and sets up its role with"
gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com cloudresourcemanager.googleapis.com --project "$PROJECT"

if [ -n "$FOLDER" ]; then
  ROLE_SCOPE=(--organization "$ORG"); ROLE_NAME="organizations/${ORG}/roles/${ROLE_ID}"
  GRANT=("${PERMISSIONS[@]}" ${ORG_PERMISSIONS[@]+"${ORG_PERMISSIONS[@]}"})
else
  ROLE_SCOPE=(--project "$PROJECT"); ROLE_NAME="projects/${PROJECT}/roles/${ROLE_ID}"
  GRANT=("${PERMISSIONS[@]}")
fi
if gcloud iam roles describe "$ROLE_ID" "${ROLE_SCOPE[@]}" >/dev/null 2>&1; then VERB=update; echo "Updating the custom role $ROLE_NAME"
else VERB=create; echo "Creating the custom role $ROLE_NAME"; fi
role_call() {
  if [ "$VERB" = update ]; then
    gcloud iam roles update "$ROLE_ID" "${ROLE_SCOPE[@]}" --description "$DESCRIPTION" --permissions "$JOINED" --stage GA --quiet
  else
    gcloud iam roles create "$ROLE_ID" "${ROLE_SCOPE[@]}" --title "Prodman reader" --description "$DESCRIPTION" --permissions "$JOINED" --stage GA --quiet
  fi
}
# a permission Google Cloud refuses in a custom role at this level is left out (named at the end) and the call tried
# again; any other error stops here with gcloud's own message
LEFT_OUT=()
TRIES=0
while :; do
  JOINED=$(IFS=,; echo "${GRANT[*]}")
  if OUT=$(role_call 2>&1 >/dev/null); then break; fi
  REFUSED=$(printf '%s\n' "$OUT" | grep -oE "[Pp]ermissions? '?[A-Za-z0-9_./-]+\.[A-Za-z0-9_]+'? (is not valid|is not supported|is invalid|cannot be used|can not be used|is not allowed)" \
    | sed -E "s/^[Pp]ermissions? '?([^' ]+)'? .*/\1/" | sort -u || true)
  NEXT=()
  for P in "${GRANT[@]}"; do
    if printf '%s\n' "$REFUSED" | grep -qxF -- "$P"; then LEFT_OUT+=("$P"); else NEXT+=("$P"); fi
  done
  TRIES=$((TRIES + 1))
  if [ -z "$REFUSED" ] || [ "${#NEXT[@]}" -eq "${#GRANT[@]}" ] || [ "${#NEXT[@]}" -eq 0 ] || [ "$TRIES" -ge 25 ]; then
    printf '%s\n' "$OUT" >&2
    echo "Could not $VERB the custom role $ROLE_NAME (gcloud's answer is above)." >&2
    exit 1
  fi
  echo "  Google Cloud does not allow ${REFUSED//$'\n'/ } in this custom role: leaving it out and trying again"
  GRANT=("${NEXT[@]}")
done

notes() {
  if [ "${#LEFT_OUT[@]}" -gt 0 ]; then
    echo
    echo "Left out of the role (Google Cloud does not allow them in a custom role here):"
    printf '  %s\n' "${LEFT_OUT[@]}"
    echo "The Prodman checks that need them will show \"needs permission\"."
  fi
  if [ -z "$FOLDER" ] && [ "${#ORG_PERMISSIONS[@]}" -gt 0 ]; then
    echo
    echo "Not in a project role: the organisation reads (${ORG_PERMISSIONS[*]})."
    echo "Prodman's organisation checks will show \"needs permission\" unless the role is set up in the organisation (--folder ID --org ID)."
  fi
}

if ! gcloud iam service-accounts describe "$SA" --project "$PROJECT" >/dev/null 2>&1; then
  echo "Creating the service account $SA"
  gcloud iam service-accounts create "$SA_ID" --project "$PROJECT" --display-name "Prodman (read-only)"
fi
if [ -n "$FOLDER" ]; then
  gcloud resource-manager folders add-iam-policy-binding "$FOLDER" --member "serviceAccount:${SA}" --role "$ROLE_NAME" --condition None >/dev/null
else
  gcloud projects add-iam-policy-binding "$PROJECT" --member "serviceAccount:${SA}" --role "$ROLE_NAME" --condition None >/dev/null
fi
echo "Bound $ROLE_NAME to $SA"

if [ "$MODE" = key ]; then
  gcloud iam service-accounts keys create prodman-reader.json --iam-account "$SA" --project "$PROJECT"
  echo "Paste the contents of prodman-reader.json in Prodman (Settings › Cloud accounts › Google Cloud › Service account key), then delete the file."
  notes
  exit 0
fi

NUMBER=$(gcloud projects describe "$PROJECT" --format "value(projectNumber)")
if ! gcloud iam workload-identity-pools describe "$POOL_ID" --project "$PROJECT" --location global >/dev/null 2>&1; then
  gcloud iam workload-identity-pools create "$POOL_ID" --project "$PROJECT" --location global --display-name "Prodman"
fi
MAPPING="google.subject=assertion.arn,attribute.aws_role=assertion.arn.extract('assumed-role/{role}/')"
CONDITION="attribute.aws_role == '${AWS_ROLE}'"
if gcloud iam workload-identity-pools providers describe "$PROVIDER_ID" --project "$PROJECT" --location global --workload-identity-pool "$POOL_ID" >/dev/null 2>&1; then
  gcloud iam workload-identity-pools providers update-aws "$PROVIDER_ID" --project "$PROJECT" --location global --workload-identity-pool "$POOL_ID" \
    --attribute-mapping "$MAPPING" --attribute-condition "$CONDITION" >/dev/null
else
  gcloud iam workload-identity-pools providers create-aws "$PROVIDER_ID" --project "$PROJECT" --location global --workload-identity-pool "$POOL_ID" \
    --account-id "$AWS_ACCOUNT" --attribute-mapping "$MAPPING" --attribute-condition "$CONDITION" >/dev/null
fi
gcloud iam service-accounts add-iam-policy-binding "$SA" --project "$PROJECT" --role roles/iam.workloadIdentityUser --condition None \
  --member "principalSet://iam.googleapis.com/projects/${NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/attribute.aws_role/${AWS_ROLE}" >/dev/null

echo
echo "Done. Copy the lines from Done to Manifest version into Prodman (Connect an account › Google Cloud › Paste what the script printed):"
echo "  Project:          $PROJECT"
echo "  Project number:   $NUMBER"
echo "  Pool:             $POOL_ID"
echo "  Provider:         $PROVIDER_ID"
echo "  Service account:  $SA"
echo "  Custom role:      $ROLE_NAME"
echo "  Manifest version: $MANIFEST_VERSION"
notes
# hosted Prodman: AWS account 554857939239, role prodData007C6C9D-westonparkroleA2DEC5AA-Lxlcrca3xWcL
