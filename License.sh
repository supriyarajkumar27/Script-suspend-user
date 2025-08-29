#!/bin/bash

# -------------------------
# CONFIG
# -------------------------
GHE_URL="https://github.company.com"       # Your GitHub Enterprise URL
ENTERPRISE="my-enterprise"                 # Enterprise slug
ADMIN_TOKEN="ghp_your_enterprise_admin_token"  # PAT with site admin rights
DAYS_INACTIVE=30

# -------------------------
# HEADERS
# -------------------------
AUTH_HEADER="Authorization: Bearer $ADMIN_TOKEN"
ACCEPT_HEADER="Accept: application/vnd.github+json"

# -------------------------
# 1. Get all users in enterprise
# -------------------------
echo "🔍 Fetching all users in enterprise: $ENTERPRISE ..."
USERS=$(curl -s -H "$AUTH_HEADER" -H "$ACCEPT_HEADER" \
    "$GHE_URL/api/v3/enterprises/$ENTERPRISE/users" | jq -r '.[].login')

# -------------------------
# 2. Check activity & suspend inactive users
# -------------------------
NOW=$(date +%s)

for USER in $USERS; do
    LAST_ACTIVE=$(curl -s -H "$AUTH_HEADER" -H "$ACCEPT_HEADER" \
        "$GHE_URL/api/v3/users/$USER" | jq -r '.updated_at')

    # Convert last active date to epoch
    LAST_ACTIVE_EPOCH=$(date -d "$LAST_ACTIVE" +%s 2>/dev/null)

    if [ -z "$LAST_ACTIVE_EPOCH" ]; then
        echo "⚠️ Could not fetch activity for $USER, skipping."
        continue
    fi

    # Days since last activity
    DIFF_DAYS=$(( (NOW - LAST_ACTIVE_EPOCH) / 86400 ))

    if [ "$DIFF_DAYS" -gt "$DAYS_INACTIVE" ]; then
        echo "⏸ $USER inactive for $DIFF_DAYS days → suspending..."
        curl -s -X PUT -H "$AUTH_HEADER" -H "$ACCEPT_HEADER" \
            "$GHE_URL/api/v3/users/$USER/suspended" -o /dev/null -w "%{http_code}\n"
    else
        echo "✅ $USER active ($DIFF_DAYS days ago)."
    fi
done
