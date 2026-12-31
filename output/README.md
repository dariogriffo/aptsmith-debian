# aptsmith

**Builds and signs an apt repository: a fast replacement for reprepro.**

aptsmith reads reprepro's `conf/`, keeps the same layout (`conf/`, `db/`,
`dists/`, `pool/`) and accepts the same commands and flags, so switching
is a change of binary name:

```sh
aptsmith -b /srv/repo includedeb bookworm ./tool_1.0-1_amd64.deb
aptsmith -b /srv/repo includedsc bookworm ./tool_1.0-1.dsc
aptsmith -b /srv/repo export
aptsmith -b /srv/repo list bookworm
aptsmith -b /srv/repo removesrc bookworm tool
```

To take over a tree that reprepro published (read and checked, nothing
changed):

```sh
aptsmith -b /srv/repo import --dry-run
aptsmith -b /srv/repo import
```

Signing uses the `SignWith:` key from `conf/distributions` through `gpg`.
State lives in `db/aptsmith-state.json` and `db/aptsmith-cache.json`;
reprepro's own database is neither read nor written.

Not covered: `update` rules from remote mirrors, the incoming queue and
`.changes` processing.

`examples/real-compare.sh` runs reprepro and aptsmith on copies of a real
repository and compares what they publish.

**[Upstream project](https://github.com/dariogriffo/aptsmith)**
