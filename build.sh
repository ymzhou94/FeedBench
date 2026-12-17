#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root=$(cd ../../.. && pwd)
: "${OHOS_TEST_KEY_PASSWORD:?Set the password for the OpenHarmony test keystore}"
export NODE_HOME="$root/prebuilts/build-tools/common/nodejs/node-v18.20.1-linux-x64"
export PATH="$NODE_HOME/bin:$PATH" CI=true
printf 'sdk.dir=%s\nnodejs.dir=%s\n' "$root/prebuilts/ohos-sdk/linux" "$NODE_HOME" > local.properties
bash "$root/prebuilts/tool/command-line-tools/6.x/hvigor/bin/hvigorw" assembleHap --mode module \
  -p product=default -p module=entry -p debuggable=false -p buildMode=release --no-daemon

sign="$root/developtools/hapsigner/dist"
out="$root/out/opi5ultra/FeedBench-public"
mkdir -p "$out"
python3 - "$sign/UnsgnedReleasedProfileTemplate.json" "$out/profile.json" <<'PY'
import json, sys
from pathlib import Path

profile = json.loads(Path(sys.argv[1]).read_text())
profile['bundle-info']['bundle-name'] = json.loads(Path('AppScope/app.json5').read_text())['app']['bundleName']
profile['validity']['not-after'] = 2051222400
profile['acls']['allowed-acls'] = []
Path(sys.argv[2]).write_text(json.dumps(profile))
PY
# OpenHarmony public test key, for the development board only.
common=(-mode localSign -signAlg SHA256withECDSA -keystoreFile "$sign/OpenHarmony.p12" -keystorePwd "$OHOS_TEST_KEY_PASSWORD" -keyPwd "$OHOS_TEST_KEY_PASSWORD")
java -jar "$sign/hap-sign-tool.jar" sign-profile "${common[@]}" -keyAlias "OpenHarmony Application Profile Release" \
  -profileCertFile "$sign/OpenHarmonyProfileRelease.pem" -inFile "$out/profile.json" -outFile "$out/profile.p7b"
java -jar "$sign/hap-sign-tool.jar" sign-app "${common[@]}" -keyAlias "OpenHarmony Application Release" \
  -appCertFile "$sign/OpenHarmonyApplication.pem" -profileFile "$out/profile.p7b" \
  -inFile entry/build/default/outputs/default/entry-default-unsigned.hap -outFile "$out/FeedBench.hap" -signCode 1
java -jar "$sign/hap-sign-tool.jar" verify-app -inFile "$out/FeedBench.hap" \
  -outCertChain "$out/cert-chain.cer" -outProfile "$out/signed-profile.p7b"
(cd "$out" && sha256sum FeedBench.hap | tee FeedBench.hap.sha256)
