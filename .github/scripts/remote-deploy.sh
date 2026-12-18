#!/usr/bin/env bash
# remote-deploy.sh: deploy one version on the server through AWS Systems Manager,
# then check the live site. Used by deploy.yml and rollback.yml.
# Needs INSTANCE_ID and SITE_URL (from the prod environment's variables).
# Usage: remote-deploy.sh <tag>
set -euo pipefail                            # stop at the first command that fails
TAG="$1"                                     # the version to deploy, e.g. 3f9c2ab

# 1. Ask the server to run deploy.sh. This returns at once, with a command ID.
echo "== Asking the server to run: /opt/nvit-site/deploy.sh $TAG"
COMMAND_ID=$(aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --comment "deploy $TAG" \
  --parameters "commands=[\"/opt/nvit-site/deploy.sh $TAG\"]" \
  --query Command.CommandId --output text)

# 2. Ask every 5 seconds whether the server has finished (at most 5 minutes)
echo "== Waiting for the server to finish (command $COMMAND_ID)"
STATUS=Pending
for _ in $(seq 1 60); do                     # 60 tries x 5 s = 5 minutes
  sleep 5
  STATUS=$(aws ssm get-command-invocation \
    --command-id "$COMMAND_ID" --instance-id "$INSTANCE_ID" \
    --query Status --output text 2>/dev/null || echo Pending)
  case "$STATUS" in Pending|InProgress|Delayed) continue ;; *) break ;; esac
done

# 3. Show what deploy.sh printed on the server, so it is in the GitHub log
echo "== What the server printed:"
aws ssm get-command-invocation \
  --command-id "$COMMAND_ID" --instance-id "$INSTANCE_ID" \
  --query '[StandardOutputContent, StandardErrorContent]' --output text

if [ "$STATUS" != "Success" ]; then
  echo "::error::The deploy on the server ended with status $STATUS"   # red line on GitHub
  exit 1
fi

# 4. Smoke test: open the real site, like a visitor, until it shows the new version
echo "== Smoke test: is $SITE_URL up, and does it show version $TAG?"
for _ in $(seq 1 10); do                     # up to 10 tries, 3 s apart
  PAGE=$(curl -fsS "$SITE_URL/" || true)    # the home page, or nothing if it is down
  if grep -q "Version: <b>$TAG</b>" <<< "$PAGE"; then
    echo "OK: $SITE_URL is serving version $TAG"
    exit 0
  fi
  sleep 3
done
echo "::error::$SITE_URL does not show version $TAG"
exit 1
