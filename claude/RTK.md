# RTK

CLI proxy that shortens command output. Write the prefix yourself on read-only commands: `rtk git status|diff|log|show`, `rtk ls`, `rtk find`, `rtk grep`, `rtk jq`, `rtk wc`, and `rtk read <file>` instead of `cat`. In a chain, prefix each one.

A hook adds the prefix when it is missing, but in auto mode that rewrite happens after the safety review, so the call is rejected and has to be repeated.

`rtk proxy <cmd>` runs a command unfiltered, for when the exact output matters. `rtk gain` shows the savings.
