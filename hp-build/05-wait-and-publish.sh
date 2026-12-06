#!/bin/bash
# Optionnel : attend la fin du build (BUILD_EXIT= dans build.log) puis lance 04-publish-results.sh.
# Ne lance pas le build. Exemple : nohup bash ~/hp-build/05-wait-and-publish.sh > ~/publish-driver.log 2>&1 &
until grep -q 'BUILD_EXIT=' "$HOME/ohos-logs/build.log" 2>/dev/null; do sleep 300; done
bash "$HOME/hp-build/04-publish-results.sh"
