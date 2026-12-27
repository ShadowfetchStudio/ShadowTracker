# CB22 · Publishing under contention

The fixture runs a copy of the packaging script from an unrelated working directory under workspace scratch. Both output paths contain spaces. Build, icon creation and signing use stand-ins. The real publication command runs on disk, including Swift and Darwin’s exclusive rename in the corrected script. The fixture checks the status, success announcement, final contents and staging cleanup.

The simulated verifier creates a competing directory with a sentinel, an empty directory, a file or a symlink to another bundle immediately before returning success. Each competing object must retain its inode and contents. The ordinary build must publish the candidate at the top level. Pre-existing output, signing denial and verification denial must all leave the target unchanged.

The script at `2ced119` passed 10 of 16 cases. For both path types it nested a bundle and reported success when a competing directory, empty directory or symlink appeared. The revision identified by SHA-256 in `after.log` passed all 16 cases. This test covers the order of filesystem operations. It does not test real signing, concurrent compilation or distribution.

From the repository root, run the candidate with the following command.

```sh
python3 -B Shadowfetch-Review/Evidence/PackagingRace/run.py
```

To reproduce the failing baseline, pass a copy of the original script. Expect exit 1.

```sh
before="$(mktemp ../../scratch/cb22-before.XXXXXXXX)"
git show 2ced119:Scripts/build-app.sh > "$before"
python3 -B Shadowfetch-Review/Evidence/PackagingRace/run.py "$before"
```
