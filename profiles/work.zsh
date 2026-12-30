# Shell settings for work computers, loaded by zsh/.zshrc

# Node
eval "$(fnm env --use-on-cd --resolve-engines --version-file-strategy=recursive --shell zsh)"

export JAVA_HOME="/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home"
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"

export HEDIA_MODULES_DIR=$HOME/hedia-team/modules

export ANDROID_HOME=$HOME/Library/Android/sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools

export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$PATH:$ANDROID_SDK_ROOT

# LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"

export PATH="$HOME/.local/bin:$PATH"

# hedia dev services
alias developer-service="cd ~/hedia-team/services/developer-service && npm install && open http://localhost:6869 && npm run dev"
alias id-service="cd ~/hedia-team/services/id-service && npm install && open http://localhost:7368 && npm run dev"
alias oauth2-service="cd ~/hedia-team/services/oauth2-service && npm install && npm run dev"
alias data-service="cd ~/hedia-team/services/data-service && npm install && npm run build && npm run setup && npm run start"
alias event-service="cd ~/hedia-team/services/event-service && npm install && npm run build && npm run setup && npm run start"
alias webhook-service="cd ~/hedia-team/services/webhook-service && npm install && npm run build && npm run setup && npm run start"
alias hedia-server="cd ~/hedia-team/services/hedia-server && npm install && npm run dev"

# hedia integration services
alias mail-service="cd ~/hedia-team/services/mail-service && npm install && npm run dev"
alias brevo-service="cd ~/hedia-team/services/brevo-service && npm install && npm run dev"

# hedia org services
alias org-service="cd ~/hedia-team/services/org-service && npm install && open http://localhost:7982 && npm run dev"
alias tracking-service="cd ~/hedia-team/services/tracking-service && npm install && npm run dev"
alias licensing-service="cd ~/hedia-team/services/licensing-service && npm install && npm run dev"
alias admin-service="cd ~/hedia-team/services/admin-service && npm install && open http://localhost:6568 && npm run dev"
alias sonarcloud-service="cd ~/hedia-team/services/sonarcloud-service && npm install && open http://localhost:8379 && npm run dev"
alias scalingo-service="cd ~/hedia-team/services/scalingo-service && npm install && open http://localhost:8367 && npm run dev"
alias github-service="cd ~/hedia-team/services/github-service && npm install && open http://localhost:7172 && npm run dev"

# hedia apps
alias hedia-app="cd ~/hedia-team/apps/app && npm install && open http://localhost:6580 && npm run dev"
alias demo-app="cd ~/hedia-team/apps/demo-app && npm install && open http://localhost:6865 && npm run dev"
alias dexcom-app="cd ~/hedia-team/apps/dexcom-app && npm install && open http://localhost:6888 && npm run dev"

# hedia other services
alias train-service="cd ~/hedia-team/services/train-service && npm install && open http://localhost:8483 && npm run dev"
alias test-service="cd ~/hedia-team/services/test-service && npm install && open http://localhost:8469/reports && npm run dev"
alias placeholder-service="cd ~/hedia-team/services/placeholder-service && npm install && open http://localhost:8076 && npm run dev"

# hedia modules
alias windfall="cd ~/hedia-team/modules/windfall && npm install && open http://localhost:8080 && npm run dev"

# hedia test
alias e2e-service="cd ~/hedia-team/test/e2e-service && npm run service"

# macminis
alias pikachu="open vnc://192.168.1.15"
alias raichu="open vnc://192.168.1.202"

alias snow="scalingo -a odometer-hedia-com env-set SNOW=true && scalingo -a odometer-hedia-com restart"
alias nosnow="scalingo -a odometer-hedia-com env-set SNOW=false && scalingo -a odometer-hedia-com restart"

# Download Cucumber features from Xray into the mobile app, e.g. hdast 109
# Needs XRAY_CLIENT_ID and XRAY_CLIENT_SECRET in ~/.zshrc.local (never in this repo)
hdast() { xray-features HDAST "$@"; }
hdat() { xray-features HDAT "$@"; }

xray-features() {
  if [ $# -ne 2 ] ; then
    echo "Usage: eg hdast 109 or hdat 109" >&2
    return 1
  fi

  if [ -z "$XRAY_CLIENT_ID" ] || [ -z "$XRAY_CLIENT_SECRET" ] ; then
    echo "Set XRAY_CLIENT_ID and XRAY_CLIENT_SECRET in ~/.zshrc.local" >&2
    return 1
  fi

  cd ~/hedia/frontend/hedia-app/packages/mobile || return 1
  rvm use ruby-3.3.8

  local token
  token=$(curl -sf -H "Content-Type: application/json" -X POST \
    --data "{ \"client_id\": \"${XRAY_CLIENT_ID}\", \"client_secret\": \"${XRAY_CLIENT_SECRET}\" }" \
    https://xray.cloud.getxray.app/api/v2/authenticate | jq -r '.')

  if [ -z "$token" ] ; then
    echo "Couldn't log in to Xray" >&2
    return 1
  fi

  curl -f -H "Authorization: Bearer ${token}" \
    "https://xray.cloud.getxray.app/api/v2/export/cucumber?keys=$1-$2" \
    --output cucumber.zip || return 1

  unzip cucumber.zip -d e2e/features
  rm cucumber.zip
}

# Usage example: kick api-hda-hedia-com
kick() { scalingo -a "$1" restart worker; }
kickall() { scalingo -a "$1" restart; }

# Usage example: tunnel odometer-hedia-dev
tunnel() { scalingo -a "$1" --region osc-fr1 db-tunnel SCALINGO_POSTGRESQL_URL; }
