#!/usr/bin/env python3
"""fb2clab.py - turn Fabric-Builder exports into a Containerlab lab that boots configured.

Inputs (both from Fabric-Builder):
  1. all-configs .txt  - Implementation > Config > "Download all configs (.txt)", SR Linux dialect
  2. .clab.yml         - Designer > Export > Containerlab

What it does:
  - splits the configs file into one startup file per SR Linux device (configs/<host>.cli)
  - strips what breaks a Containerlab boot: "enter candidate", "commit ...", comments,
    and the mgmt0 / mgmt network-instance lines (Containerlab owns the management port)
  - rebuilds the topology links from the per-interface "# -> peer:port" lines in the configs,
    so the lab cables match the cable pull sheet and the configs exactly
  - adds startup-config to every node and (optionally) pins the SR Linux image tag

Usage:
  python3 fb2clab.py all-configs.txt fabric.clab.yml [--image ghcr.io/nokia/srlinux:TAG] [--out lab.clab.yml]
  Light lab for laptops with 16 GB RAM or less - keep only some switches:
  python3 fb2clab.py all-configs.txt fabric.clab.yml --nodes spine-01,spine-02,leaf-01,leaf-02
"""
import argparse
import pathlib
import re
import sys

import yaml  # pip install pyyaml

HEADER = re.compile(r"^#\s+(\S+)\s+-\s+(.+?)\s+\((SR Linux|SR OS)\)\s*$")
PEER = re.compile(r"^#\s*->\s*(\S+?):(\S+)")
IFACE = re.compile(r"^set\s+/\s+interface\s+(ethernet-\S+)\s+admin-state\s+enable")
KEEP = re.compile(r"^(set|delete)\s")
GROUP_AFI = re.compile(r"^set / network-instance (\S+) protocols bgp group \S+ afi-safi (\S+) admin-state enable")
GLOBAL_AFI = re.compile(r"^set / network-instance (\S+) protocols bgp afi-safi (\S+) admin-state enable")
MULTIPATH = re.compile(r"^(set / network-instance \S+ protocols bgp (?:group \S+ )?afi-safi \S+ multipath) maximum-paths (\d+)$")
DROP = re.compile(r"^(enter candidate|commit\b)|interface mgmt0|network-instance mgmt\b")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("configs")
    ap.add_argument("topology")
    ap.add_argument("--image", help="e.g. ghcr.io/nokia/srlinux:26.3.1")
    ap.add_argument("--out", default="lab.clab.yml")
    ap.add_argument("--config-dir", default="configs")
    ap.add_argument("--short-names", action="store_true",
                    help="drop the clab-<lab>- prefix so nodes are reachable as leaf-01, spine-01")
    ap.add_argument("--nodes", help="comma-separated node names to keep, e.g. spine-01,spine-02,leaf-01,leaf-02")
    a = ap.parse_args()

    # 1. split the combined file per device (SR OS devices are skipped)
    devices, skipped, cur = {}, [], None
    with open(a.configs, encoding="utf-8") as f:
        for raw in f:
            line = raw.rstrip("\n")
            m = HEADER.match(line)
            if m:
                if m.group(3) == "SR Linux":
                    cur = m.group(1)
                    devices[cur] = []
                else:
                    cur = None
                    skipped.append(m.group(1))
                continue
            if cur:
                devices[cur].append(line)
    if not devices:
        sys.exit("No SR Linux device headers found. Was the config dialect set to SR Linux?")

    # 2. clean each config and collect links from "# -> peer:port" + the next interface line
    outdir = pathlib.Path(a.config_dir)
    outdir.mkdir(exist_ok=True)
    links = set()
    fixed = set()
    mpfixed = set()
    for host, lines in devices.items():
        peer, clean = None, []
        for l in lines:
            m = PEER.match(l)
            if m:
                peer = (m.group(1), m.group(2))
                continue
            m = IFACE.match(l)
            if m and peer:
                links.add(tuple(sorted([f"{host}:{m.group(1)}", f"{peer[0]}:{peer[1]}"])))
                peer = None
            # keep only CLI commands: drops comments, banners and notes between devices
            if not KEEP.match(l.strip()) or DROP.search(l):
                continue
            l = l.strip()
            # SR Linux 26.3 wants "multipath ebgp maximum-paths N" (Fabric-Builder v189 writes it without ebgp)
            mp = MULTIPATH.match(l)
            if mp:
                l = f"{mp.group(1)} ebgp maximum-paths {mp.group(2)}"
                mpfixed.add(host)
            clean.append(l)
        # SR Linux 26.3 refuses BGP with no address family enabled at the
        # instance level; Fabric-Builder only enables it per peer group. Add it.
        have = {GLOBAL_AFI.match(c).groups() for c in clean if GLOBAL_AFI.match(c)}
        need = []
        for c in clean:
            m = GROUP_AFI.match(c)
            if m and m.groups() not in have:
                have.add(m.groups())
                need.append(f"set / network-instance {m.group(1)} protocols bgp afi-safi {m.group(2)} admin-state enable")
        if need:
            fixed.add(host)
            clean += need
        (outdir / f"{host}.cli").write_text("\n".join(clean) + "\n", encoding="utf-8")

    # 3. patch the topology
    with open(a.topology, encoding="utf-8") as f:
        topo = yaml.safe_load(f)
    if a.short_names:
        topo = {k: v for k, v in [("name", topo.get("name")), ("prefix", "")] + list(topo.items())
                if k not in ("name", "prefix") or v is not None}
    t = topo["topology"]
    nodes = t["nodes"]
    if a.nodes:
        keep = [n.strip() for n in a.nodes.split(",") if n.strip()]
        unknown = [n for n in keep if n not in nodes]
        if unknown:
            sys.exit("--nodes names not in the topology: " + ", ".join(unknown))
        for n in list(nodes):
            if n not in keep:
                del nodes[n]
    if a.image:
        t.setdefault("kinds", {}).setdefault("nokia_srlinux", {})["image"] = a.image
    for n, spec in nodes.items():
        if n in devices:
            spec["startup-config"] = f"{a.config_dir}/{n}.cli"
        else:
            print(f"WARN: node {n} has no SR Linux config - it will boot empty", file=sys.stderr)
    extra = sorted(h for h in devices if h not in nodes and not a.nodes)
    if extra:
        print("WARN: configs with no matching node (hostname pattern differs?): " + ", ".join(extra), file=sys.stderr)
    if fixed:
        print(f"INFO: added instance-level BGP address families on {len(fixed)} switches "
              "(required by SR Linux 26.3)", file=sys.stderr)
    if mpfixed:
        print(f"INFO: rewrote BGP multipath as 'multipath ebgp maximum-paths' on {len(mpfixed)} switches "
              "(SR Linux 26.3 syntax)", file=sys.stderr)
    if fixed or mpfixed:
        print("NOTE: these configs come from a Fabric-Builder release older than fb-v190 and were patched "
              "to boot. To test the current site, hard-refresh fabric-builder.com and download them again.",
              file=sys.stderr)
    if skipped:
        print("INFO: skipped SR OS devices: " + ", ".join(skipped), file=sys.stderr)

    kept = [l for l in sorted(links) if all(e.split(":")[0] in nodes for e in l)]
    dropped = len(links) - len(kept)
    old = len(t.get("links") or [])
    t["links"] = [{"endpoints": list(l)} for l in kept]
    with open(a.out, "w", encoding="utf-8") as f:
        f.write("# Generated by fb2clab.py from Fabric-Builder exports\n")
        yaml.safe_dump(topo, f, sort_keys=False, default_flow_style=False)

    print(f"wrote {a.out}: {len(nodes)} nodes, {len(kept)} links "
          f"(export had {old}; {dropped} dropped to devices outside the lab), "
          f"{len(devices)} configs in {a.config_dir}/")


if __name__ == "__main__":
    main()
