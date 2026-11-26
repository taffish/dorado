#!/bin/sh
set -eu

mode="${1:-all}"
tmp=""
finish() {
    result=$?
    trap - EXIT
    if [ "$result" -ne 0 ]; then
        printf >&2 'DORADO_SMOKE_FAIL mode=%s exit=%s\n' "$mode" "$result"
        if [ -n "$tmp" ] && [ -d "$tmp" ]; then
            find "$tmp" -maxdepth 1 -type f -name '*.log' -exec tail -c 12000 '{}' \; >&2
        fi
    fi
    case "$tmp" in
        /tmp/taf-dorado-*) if [ -d "$tmp" ] && [ ! -L "$tmp" ]; then cd /tmp; rm -rf -- "$tmp"; fi ;;
    esac
    exit "$result"
}
trap finish EXIT

run_help() {
    dorado trim --help 2>&1 | grep -F -- "--sequencing-kit" >/dev/null
    dorado aligner --help 2>&1 | grep -F -- "--mm2-opts" >/dev/null
    dorado summary --help 2>&1 | grep -F -- "--recursive" >/dev/null
    dorado demux --help 2>&1 | grep -F -- "--kit-name" >/dev/null
    dorado download --list-structured 2>/dev/null | grep -F 'simplex_models' >/dev/null
}

run_licences() {
    tmp="$(mktemp -d /tmp/taf-dorado-licences-XXXXXXXX)"
    dorado --licences > "$tmp/licences.log"
    grep -F "Third party licences:" "$tmp/licences.log" >/dev/null
    grep -F "minimap2" "$tmp/licences.log" >/dev/null
    grep -F "htslib" "$tmp/licences.log" >/dev/null
    rm -rf -- "$tmp"
}

run_trim() {
    tmp="$(mktemp -d /tmp/taf-dorado-trim-XXXXXXXX)"
    cd "$tmp"
    printf '%s\n' "@read1" "ACGTACGTACGTACGTACGT" "+" "####################" > reads.fq
    dorado trim reads.fq --sequencing-kit SQK-LSK114 --emit-fastq > trimmed.fq 2>trim.log
    test -s trimmed.fq
    grep -F "@read1" trimmed.fq >/dev/null
    test "$(sed -n '2p' trimmed.fq)" = "ACGTACGTACGTACGTACGT"
    test "$(sed -n '4p' trimmed.fq)" = "####################"
    rm -rf "$tmp"
}

run_aligner() {
    tmp="$(mktemp -d /tmp/taf-dorado-aligner-XXXXXXXX)"
    cd "$tmp"
    printf '%s\n' ">chr1" "ACGTACGTACGTACGTACGTACGTACGTACGT" > ref.fa
    printf '%s\n' "@read1" "ACGTACGTACGTACGT" "+" "################" > reads.fq
    dorado aligner ref.fa reads.fq > aligned.bam 2>aligner.log
    test -s aligned.bam
    rm -rf "$tmp"
}

run_model_contract() {
    tmp="$(mktemp -d /tmp/taf-dorado-model-contract-XXXXXXXX)"
    dorado-download-models --help > "$tmp/help.txt"
    grep -F -- "--confirm-authorized-local-import" "$tmp/help.txt" >/dev/null
    grep -F "TAFFISH performs no model download" "$tmp/help.txt" >/dev/null
    grep -F "selector defaults to all." "$tmp/help.txt" >/dev/null
    dorado-download-models --list-models > "$tmp/catalog.tsv"
    test "$(wc -l < "$tmp/catalog.tsv")" -eq 167
    grep -F "$(printf 'simplex\tdna_r10.4.1_e8.2_400bps_hac@v6.0.0\t5812471f26a59a717f8d56c2dffe5db603426cbf7701f9361ad3ad1f84ee51f6\tunknown')" "$tmp/catalog.tsv" >/dev/null
    grep -F "$(printf 'simplex\tdna_r10.4.1_e8.2_400bps_hac@v6.1.0\t2a4baa4b6f9e38583c12a040b44e2395f3517ce3fb36a76e1e16e2173fa1f951\tunknown')" "$tmp/catalog.tsv" >/dev/null
    grep -F "$(printf 'simplex\trna004_fast@v6.0.0\t1efd56cebc1814a84148b6abc4b7e8ba8f690c7285fc6f972fce40546dd569cc\tunknown')" "$tmp/catalog.tsv" >/dev/null
    dorado-download-models \
      --dry-run \
      --model-root "$tmp/not-created" \
      --min-free-gb 0 \
      --model dna_r10.4.1_e8.2_400bps_hac@v6.0.0 \
      --model rna004_fast@v6.0.0 > "$tmp/plan.txt"
    grep -F "expected_archive_bytes: unknown" "$tmp/plan.txt" >/dev/null
    grep -F "Resource license status: license-not-established-local-import-only" "$tmp/plan.txt" >/dev/null
    grep -F "local_archive: required rna004_fast@v6.0.0.zip via --archive-dir" "$tmp/plan.txt" >/dev/null
    grep -F "Installation concurrency: 1" "$tmp/plan.txt" >/dev/null
    grep -F "taffish-dorado-model-download-disabled" /usr/local/bin/dorado >/dev/null
    grep -F -- "--runtime-check" /usr/local/bin/dorado >/dev/null
    (cd /opt/dorado/share/dorado && sha256sum -c model-catalog.json.sha256 >/dev/null)
    python3 - <<'PY'
import json
from pathlib import Path

catalog = json.loads(Path("/opt/dorado/share/dorado/model-catalog.json").read_text())
assert catalog["resource_license"] == {
    "archive_source": "official-ont-cdn",
    "automatic_acquisition": "not-provided",
    "separate_model_terms": "not-established-by-authoritative-source",
    "site_reuse": "conditional-on-applicable-ont-authorization",
    "software_license_is_not_asserted_to_cover_model_archives": True,
    "taffish_acquisition": "authorized-local-archive-import-only",
}
PY
    if command -v dorado-upstream >/dev/null 2>&1; then
      echo "unguarded dorado-upstream alias is exposed" >&2
      exit 1
    fi
    if grep -E 'urlopen|urllib.request|Downloading .*attempt' /usr/local/bin/dorado-download-models >/dev/null; then
      echo "model import helper unexpectedly contains an automatic network path" >&2
      exit 1
    fi
    dorado download --help 2>&1 | grep -F -- "--models-directory" >/dev/null
    test ! -e "$tmp/not-created"
    if dorado-download-models --dry-run --model-root "$tmp/no-selector" --min-free-gb 0 >/dev/null 2>&1; then
      echo "model helper unexpectedly accepted no selector" >&2
      exit 1
    fi
    for selector in all hac 'dna_*' does-not-exist; do
      if dorado-download-models --dry-run --model-root "$tmp/reject" --min-free-gb 0 --model "$selector" >/dev/null 2>&1; then
        echo "model helper unexpectedly accepted selector: $selector" >&2
        exit 1
      fi
    done
    if dorado-download-models --dry-run --model-root "$tmp/duplicate" --min-free-gb 0 \
      --model rna004_fast@v6.0.0 --model rna004_fast@v6.0.0 >/dev/null 2>&1; then
      echo "model helper unexpectedly accepted duplicate selectors" >&2
      exit 1
    fi
    if dorado-download-models --dry-run --model-root /tmp/.. --min-free-gb 0 \
      --model rna004_fast@v6.0.0 >/dev/null 2>&1; then
      echo "model helper accepted a path resolving to filesystem root" >&2
      exit 1
    fi
    for invalid_space in nan inf -inf; do
      if dorado-download-models --dry-run --model-root "$tmp/space" \
        --min-free-gb "$invalid_space" --model rna004_fast@v6.0.0 >/dev/null 2>&1; then
        echo "model helper accepted non-finite free-space floor: $invalid_space" >&2
        exit 1
      fi
    done
    if dorado-download-models \
      --model-root /model-install/2.2.0 \
      --archive-dir "$tmp/missing-archives" \
      --min-free-gb 0 \
      --model rna004_fast@v6.0.0 \
      --confirm-authorized-local-import >"$tmp/ephemeral.out" 2>"$tmp/ephemeral.err"; then
      echo "model helper accepted an ephemeral default install root" >&2
      exit 1
    fi
    grep -F "refusing a non-persistent install" "$tmp/ephemeral.err" >/dev/null
    rm -rf "$tmp"
}

run_model_fixture() {
    tmp="$(mktemp -d /tmp/taf-dorado-model-fixture-XXXXXXXX)"
    python3 - "$tmp" <<'PY'
from hashlib import sha256
import importlib.machinery
import json
import os
from pathlib import Path
import shutil
import signal
import stat
import sys
import zipfile

work = Path(sys.argv[1])
module = importlib.machinery.SourceFileLoader(
    "dorado_download_models", "/usr/local/bin/dorado-download-models"
).load_module()
catalog = {
    "catalog_identity_sha256": "fixture-catalog-v1",
    "dorado_version": module.DORADO_VERSION,
}
fixture_entries = {}
archives = work / "archives"
archives.mkdir()

def make_archive(model_id, files):
    path = archives / f"{model_id}.zip"
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as bundle:
        for relative, content in files.items():
            bundle.writestr(f"{model_id}/{relative}", content)
    return path

def make_fixed_archive(path, model_id, payload):
    info = zipfile.ZipInfo(
        f"{model_id}/weights.tensor", date_time=(2020, 1, 1, 0, 0, 0)
    )
    info.compress_type = zipfile.ZIP_STORED
    info.external_attr = 0o100644 << 16
    with zipfile.ZipFile(path, "w") as bundle:
        bundle.writestr(info, payload)

def entry_for(model_id, archive, url="https://example.invalid/model.zip"):
    return module.CatalogEntry(
        model_id=model_id,
        model_type="fixture",
        archive_sha256=module.sha256(archive),
        url=url,
        expected_archive_bytes=archive.stat().st_size,
    )

root = work / "root"
root.mkdir()
model_a = "fixture-model-a@v1"
archive_a = make_archive(model_a, {"config.toml": "[model]\n", "weights.tensor": b"abc"})
original_archive_a = archive_a.read_bytes()
entry_a = entry_for(model_a, archive_a)
fixture_entries[model_a] = entry_a
lock = module.acquire_lock(root)
try:
    assert module.install_entry(root, entry_a, catalog, fixture_entries, archives, False, 0) == "installed"
finally:
    lock.close()
manifest = module.verify_root(root, catalog, fixture_entries, thorough=True)
assert manifest["members"] == [model_a]
assert oct((root / model_a).stat().st_mode & 0o777) == "0o755"
assert oct((root / model_a / "config.toml").stat().st_mode & 0o777) == "0o644"
assert not any((root / module.CONTROL_DIR / "staging").iterdir())

# Local archive paths cannot overlap the live root, and preflight is non-mutating.
ready_before_overlap_checks = (root / module.ROOT_READY).read_bytes()
model_before_overlap_checks = (root / model_a / "weights.tensor").read_bytes()
for archive_candidate in (root, root / "archives"):
    try:
        module.require_separate_resource_paths(root, archive_candidate)
    except module.InstallError:
        pass
    else:
        raise AssertionError("resource path overlap was accepted")
assert (root / module.ROOT_READY).read_bytes() == ready_before_overlap_checks
assert (root / model_a / "weights.tensor").read_bytes() == model_before_overlap_checks

# An install without an independently acquired local ZIP is refused.
missing_id = "fixture-model-local-import-required@v1"
missing_archive = make_archive(missing_id, {"weights.tensor": b"local"})
missing_entry = entry_for(missing_id, missing_archive)
fixture_entries[missing_id] = missing_entry
try:
    module.install_entry(root, missing_entry, catalog, fixture_entries, None, False, 0)
except module.InstallError as error:
    assert "local-import only" in str(error)
else:
    raise AssertionError("model helper acquired a model without --archive-dir")
assert not (root / missing_id).exists()
fixture_entries.pop(missing_id)

# Validation, extraction and the receipt must use one private immutable snapshot.
# Replacing the caller path or rewriting its inode after validation cannot change
# the bytes imported from that snapshot.
for race_kind in ("path-swap", "inode-rewrite"):
    race_id = f"fixture-model-{race_kind}@v1"
    race_root = work / f"root-{race_kind}"
    race_root.mkdir()
    race_archive = archives / f"{race_id}.zip"
    evil_archive = work / f"{race_id}.evil.zip"
    good_payload = b"good-payload"
    evil_payload = b"evil-payload"
    make_fixed_archive(race_archive, race_id, good_payload)
    make_fixed_archive(evil_archive, race_id, evil_payload)
    assert race_archive.stat().st_size == evil_archive.stat().st_size
    race_entry = entry_for(race_id, race_archive)
    fixture_entries[race_id] = race_entry
    original_safe_extract_model = module.safe_extract_model

    def mutate_source_then_extract(snapshot, staging, model_id, *, kind=race_kind):
        if kind == "path-swap":
            os.replace(evil_archive, race_archive)
        else:
            replacement = evil_archive.read_bytes()
            with race_archive.open("r+b") as source:
                source.seek(0)
                source.write(replacement)
                source.truncate()
                source.flush()
                os.fsync(source.fileno())
        return original_safe_extract_model(snapshot, staging, model_id)

    module.safe_extract_model = mutate_source_then_extract
    try:
        assert module.install_entry(
            race_root,
            race_entry,
            catalog,
            fixture_entries,
            archives,
            False,
            0,
        ) == "installed"
    finally:
        module.safe_extract_model = original_safe_extract_model
    assert (race_root / race_id / "weights.tensor").read_bytes() == good_payload
    race_manifest = module.verify_root(
        race_root, catalog, fixture_entries, thorough=True
    )
    assert race_manifest["members"] == [race_id]
    race_member, _ = module.control_paths(race_root, race_id)
    assert json.loads(race_member.read_text())["archive_sha256"] == race_entry.archive_sha256
    assert not any((race_root / module.CONTROL_DIR / "staging").iterdir())
    fixture_entries.pop(race_id)

def expect_root_rejected():
    try:
        module.verify_root(root, catalog, fixture_entries, thorough=True)
    except module.InstallError:
        return
    raise AssertionError("tampered prepared root was accepted")

# Self-consistent but catalog-mismatched member metadata is rejected.
member_manifest, member_ready = module.control_paths(root, model_a)
saved_member_manifest = member_manifest.read_bytes()
saved_member_ready = member_ready.read_bytes()
tampered = json.loads(saved_member_manifest)
tampered["archive_sha256"] = "0" * 64
module.atomic_write(member_manifest, module.json_bytes(tampered))
ready = json.loads(saved_member_ready)
ready["manifest_sha256"] = module.sha256(member_manifest)
module.atomic_write(member_ready, module.json_bytes(ready))
expect_root_rejected()
module.atomic_write(member_manifest, saved_member_manifest)
module.atomic_write(member_ready, saved_member_ready)

tampered = json.loads(saved_member_manifest)
tampered["catalog_identity_sha256"] = "wrong-catalog"
module.atomic_write(member_manifest, module.json_bytes(tampered))
ready = json.loads(saved_member_ready)
ready["manifest_sha256"] = module.sha256(member_manifest)
module.atomic_write(member_ready, module.json_bytes(ready))
expect_root_rejected()
module.atomic_write(member_manifest, saved_member_manifest)
module.atomic_write(member_ready, saved_member_ready)

# Root ready/manifest schemas and identities are not trusted by self-consistency alone.
root_manifest = root / module.ROOT_MANIFEST
root_ready = root / module.ROOT_READY
saved_root_manifest = root_manifest.read_bytes()
saved_root_ready = root_ready.read_bytes()
ready = json.loads(saved_root_ready)
ready["schema"] = "garbage"
module.atomic_write(root_ready, module.json_bytes(ready))
expect_root_rejected()
module.atomic_write(root_ready, saved_root_ready)

tampered = json.loads(saved_root_manifest)
tampered["catalog_identity_sha256"] = "wrong-catalog"
module.atomic_write(root_manifest, module.json_bytes(tampered))
ready = json.loads(saved_root_ready)
ready["manifest_sha256"] = module.sha256(root_manifest)
module.atomic_write(root_ready, module.json_bytes(ready))
expect_root_rejected()
module.atomic_write(root_manifest, saved_root_manifest)
module.atomic_write(root_ready, saved_root_ready)

# Metadata-read failure occurs before any transaction directory or live mutation.
staging_parent = root / module.CONTROL_DIR / "staging"
staging_before_read_failure = sorted(path.name for path in staging_parent.iterdir())
root_ready_before_read_failure = root_ready.read_bytes()
model_before_read_failure = (root / model_a / "weights.tensor").read_bytes()
original_path_read_bytes = Path.read_bytes
def fail_previous_manifest_read(path):
    if path == member_manifest:
        raise OSError("injected previous-manifest read failure")
    return original_path_read_bytes(path)
Path.read_bytes = fail_previous_manifest_read
try:
    try:
        module.install_entry(root, entry_a, catalog, fixture_entries, archives, True, 0)
    except OSError as error:
        assert "injected previous-manifest read failure" in str(error)
    else:
        raise AssertionError("injected previous-manifest read failure was ignored")
finally:
    Path.read_bytes = original_path_read_bytes
assert sorted(path.name for path in staging_parent.iterdir()) == staging_before_read_failure
assert root_ready.read_bytes() == root_ready_before_read_failure
assert (root / model_a / "weights.tensor").read_bytes() == model_before_read_failure
module.verify_root(root, catalog, fixture_entries, thorough=True)

# Package release/build provenance is recorded but is not the external model identity.
member = json.loads(saved_member_manifest)
member["prepared_by_app_release"] = "2.2.0-r99"
member["prepared_by_runtime_version"] = "2.2.0+future-packaging-build"
module.atomic_write(member_manifest, module.json_bytes(member))
ready = json.loads(saved_member_ready)
ready["manifest_sha256"] = module.sha256(member_manifest)
module.atomic_write(member_ready, module.json_bytes(ready))
root_value = json.loads(saved_root_manifest)
root_value["prepared_by_app_release"] = "2.2.0-r99"
root_value["prepared_by_runtime_version"] = "2.2.0+future-packaging-build"
module.atomic_write(root_manifest, module.json_bytes(root_value))
ready = json.loads(saved_root_ready)
ready["manifest_sha256"] = module.sha256(root_manifest)
module.atomic_write(root_ready, module.json_bytes(ready))
module.verify_root(root, catalog, fixture_entries, thorough=True)
module.atomic_write(member_manifest, saved_member_manifest)
module.atomic_write(member_ready, saved_member_ready)
module.atomic_write(root_manifest, saved_root_manifest)
module.atomic_write(root_ready, saved_root_ready)

# Every control-directory component rejects symlinks.
control_root = work / "control-root"
control_root.mkdir()
module.require_control_layout(control_root, create=True)
outside_control = work / "outside-control"
outside_control.mkdir()
for relative in (
    Path(module.CONTROL_DIR),
    Path(module.CONTROL_DIR) / "models",
    Path(module.CONTROL_DIR) / "locks",
    Path(module.CONTROL_DIR) / "staging",
):
    path = control_root / relative
    backup = path.with_name(path.name + ".real")
    path.rename(backup)
    path.symlink_to(outside_control, target_is_directory=True)
    try:
        module.require_control_layout(control_root, create=True)
    except module.InstallError:
        pass
    else:
        raise AssertionError(f"symlinked control directory was accepted: {relative}")
    path.unlink()
    backup.rename(path)

# Force must reject member metadata symlinks before archive access or mutation.
live_ready_before = root_ready.read_bytes()
live_model_before = (root / model_a / "weights.tensor").read_bytes()
outside_manifest = work / "outside-member-manifest.json"
outside_manifest.write_bytes(b"outside must remain unchanged\n")
member_manifest.unlink()
member_manifest.symlink_to(outside_manifest)
original_archive_for_entry = module.archive_for_entry
def acquisition_must_not_run(*_args, **_kwargs):
    raise AssertionError("archive acquisition was reached before metadata preflight")
module.archive_for_entry = acquisition_must_not_run
try:
    try:
        module.install_entry(root, entry_a, catalog, fixture_entries, archives, True, 0)
    except module.InstallError:
        pass
    else:
        raise AssertionError("forced install accepted a member manifest symlink")
finally:
    module.archive_for_entry = original_archive_for_entry
assert member_manifest.is_symlink()
assert outside_manifest.read_bytes() == b"outside must remain unchanged\n"
assert root_ready.read_bytes() == live_ready_before
assert (root / model_a / "weights.tensor").read_bytes() == live_model_before
member_manifest.unlink()
module.atomic_write(member_manifest, saved_member_manifest)

# A dangling member ready marker is rejected by the same force preflight.
member_ready.unlink()
member_ready.symlink_to(work / "missing-member-ready")
try:
    module.install_entry(root, entry_a, catalog, fixture_entries, archives, True, 0)
except module.InstallError:
    pass
else:
    raise AssertionError("forced install accepted a dangling member ready symlink")
assert member_ready.is_symlink()
assert root_ready.read_bytes() == live_ready_before
assert (root / model_a / "weights.tensor").read_bytes() == live_model_before
member_ready.unlink()
module.atomic_write(member_ready, saved_member_ready)

# Root metadata symlinks are rejected before a rebuild can remove or overwrite them.
root_inventory = root / module.ROOT_INVENTORY
saved_root_inventory = root_inventory.read_bytes()
for path, saved in (
    (root_manifest, saved_root_manifest),
    (root_inventory, saved_root_inventory),
    (root_ready, saved_root_ready),
):
    outside = work / ("outside-" + path.name)
    outside.write_bytes(b"outside root metadata must remain unchanged\n")
    path.unlink()
    path.symlink_to(outside)
    try:
        module.rebuild_root_metadata(root, catalog, fixture_entries, thorough=True)
    except module.InstallError:
        pass
    else:
        raise AssertionError(f"root metadata symlink was accepted: {path.name}")
    assert path.is_symlink()
    assert outside.read_bytes() == b"outside root metadata must remain unchanged\n"
    assert (root / model_a / "weights.tensor").read_bytes() == live_model_before
    path.unlink()
    module.atomic_write(path, saved)
module.verify_root(root, catalog, fixture_entries, thorough=True)

# An interrupt immediately after the old model rename is recovered from the
# filesystem backup receipt, without relying on a later Python stage flag.
ready_before_backup_interrupt = root_ready.read_bytes()
model_before_backup_interrupt = (root / model_a / "weights.tensor").read_bytes()
original_replace = module.move_directory
def interrupt_after_backup_rename(source, destination):
    result = original_replace(source, destination)
    if Path(source) == root / model_a and ".backup-" in Path(destination).name:
        raise KeyboardInterrupt("injected post-backup-rename interrupt")
    return result
module.move_directory = interrupt_after_backup_rename
try:
    try:
        module.install_entry(root, entry_a, catalog, fixture_entries, archives, True, 0)
    except KeyboardInterrupt as error:
        assert "post-backup-rename" in str(error)
    else:
        raise AssertionError("post-backup-rename interrupt was ignored")
finally:
    module.move_directory = original_replace
assert root_ready.read_bytes() == ready_before_backup_interrupt
assert (root / model_a / "weights.tensor").read_bytes() == model_before_backup_interrupt
assert not any(staging_parent.iterdir())
module.verify_root(root, catalog, fixture_entries, thorough=True)

# A complete installation is idempotent and needs no archive or network.
archive_a.unlink()
assert module.install_entry(root, entry_a, catalog, fixture_entries, archives, False, 0) == "verified-existing"
module.verify_root(root, catalog, fixture_entries, thorough=True)

# Main's verified-existing path is read-only and does not redundantly rebuild root metadata.
ready_before_main = root_ready.read_bytes()
original_load_catalog = module.load_catalog
original_require_install_mount = module.require_install_mount
original_rebuild_root_metadata = module.rebuild_root_metadata
module.load_catalog = lambda: (catalog, fixture_entries)
module.require_install_mount = lambda _root: None
def unexpected_rebuild(*_args, **_kwargs):
    raise AssertionError("main redundantly rebuilt verified root metadata")
module.rebuild_root_metadata = unexpected_rebuild
try:
    assert module.main([
        "--model-root", str(root),
        "--archive-dir", str(archives),
        "--model", model_a,
        "--min-free-gb", "0",
        "--confirm-authorized-local-import",
    ]) == 0
finally:
    module.load_catalog = original_load_catalog
    module.require_install_mount = original_require_install_mount
    module.rebuild_root_metadata = original_rebuild_root_metadata
assert root_ready.read_bytes() == ready_before_main

# Corruption is detected rather than treated as an existing complete model.
target = root / model_a / "weights.tensor"
original = target.read_bytes()
target.write_bytes(b"corrupt")
try:
    module.verify_root(root, catalog, fixture_entries, thorough=True)
except module.InstallError:
    pass
else:
    raise AssertionError("corrupt installed model was accepted")
target.write_bytes(original)
os.chmod(target, 0o644)
module.verify_root(root, catalog, fixture_entries, thorough=True)

# Runtime validation enforces the documented shared-safe modes, not only hashes.
os.chmod(target, 0o666)
expect_root_rejected()
os.chmod(target, 0o644)
model_a_root = root / model_a
os.chmod(model_a_root, 0o777)
expect_root_rejected()
os.chmod(model_a_root, 0o755)
module.verify_root(root, catalog, fixture_entries, thorough=True)

# An empty same-name directory is not a successful installation; --force replaces it.
model_b = "fixture-model-b@v1"
archive_b = make_archive(model_b, {"config.toml": "[model]\n", "weights.tensor": b"xyz"})
entry_b = entry_for(model_b, archive_b)
fixture_entries[model_b] = entry_b
(root / model_b).mkdir()
try:
    module.install_entry(root, entry_b, catalog, fixture_entries, archives, False, 0)
except module.InstallError:
    pass
else:
    raise AssertionError("empty existing directory was accepted")
assert module.install_entry(root, entry_b, catalog, fixture_entries, archives, True, 0) == "installed"
assert module.verify_root(root, catalog, fixture_entries, thorough=True)["member_count"] == 2
assert not any(staging_parent.iterdir())

# Unsafe extraction fails before promotion and does not invalidate the live root.
bad_id = "fixture-model-bad@v1"
bad_archive = archives / f"{bad_id}.zip"
with zipfile.ZipFile(bad_archive, "w") as bundle:
    bundle.writestr(f"{bad_id}/../escape", "bad")
bad_entry = entry_for(bad_id, bad_archive)
staging_before_unsafe_zip = sorted(path.name for path in staging_parent.iterdir())
try:
    module.install_entry(root, bad_entry, catalog, fixture_entries, archives, False, 0)
except module.InstallError:
    pass
else:
    raise AssertionError("unsafe ZIP member was accepted")
assert not (root / bad_id).exists()
assert sorted(path.name for path in staging_parent.iterdir()) == staging_before_unsafe_zip
module.verify_root(root, catalog, fixture_entries, thorough=True)

# A failure after promotion rolls a forced replacement back to the old tree.
archive_a.write_bytes(original_archive_a)
replacement = entry_a
old_bytes = (root / model_a / "weights.tensor").read_bytes()
staging_before_rollback = sorted(path.name for path in staging_parent.iterdir())
original_writer = module.write_member_metadata
def fail_writer(*_args, **_kwargs):
    raise module.InstallError("injected metadata failure")
module.write_member_metadata = fail_writer
try:
    try:
        module.install_entry(root, replacement, catalog, fixture_entries, archives, True, 0)
    except module.InstallError as error:
        assert "injected metadata failure" in str(error), str(error)
    else:
        raise AssertionError("injected post-promotion failure was ignored")
finally:
    module.write_member_metadata = original_writer
assert (root / model_a / "weights.tensor").read_bytes() == old_bytes
assert sorted(path.name for path in staging_parent.iterdir()) == staging_before_rollback
module.verify_root(root, catalog, fixture_entries, thorough=True)

# New-member preflight and runtime discovery enforce the same whole-library gate.
def fingerprint(path):
    return {str(p.relative_to(path)): (stat.S_IMODE(p.lstat().st_mode), module.sha256(p))
            for p in path.rglob("*") if p.is_file() and not p.is_symlink()}

for corruption in ("catalog", "orphan", "old-staging", "same-size", "metadata-mode"):
    saved_manifest = root_manifest.read_bytes()
    saved_tensor = target.read_bytes()
    if corruption == "catalog":
        changed = json.loads(saved_manifest)
        changed["catalog_identity_sha256"] = "wrong"
        root_manifest.write_bytes(module.json_bytes(changed))
    elif corruption == "orphan":
        orphan = root / module.CONTROL_DIR / "models" / "orphan.ready"
        orphan.write_text("{}\n")
    elif corruption == "old-staging":
        orphan = staging_parent / "older-recovery"
        orphan.mkdir()
        (orphan / "preserve").write_text("previous transaction")
    elif corruption == "metadata-mode":
        root_manifest.chmod(0o666)
    else:
        target.write_bytes(b"!" * len(saved_tensor))
    before = fingerprint(root)
    original_load_catalog = module.load_catalog
    module.load_catalog = lambda: (catalog, fixture_entries)
    try:
        for operation in (
            lambda: module.main(["--runtime-check", "--model-root", str(root)]),
            lambda: module.install_entry(root, entry_b, catalog, fixture_entries, archives, True, 0),
        ):
            try:
                operation()
            except module.InstallError:
                pass
            else:
                raise AssertionError(f"whole-library gate accepted {corruption}")
            assert fingerprint(root) == before, corruption
    finally:
        module.load_catalog = original_load_catalog
        root_manifest.write_bytes(saved_manifest)
        root_manifest.chmod(0o644)
        target.write_bytes(saved_tensor)
        if corruption == "orphan":
            orphan.unlink()
        elif corruption == "old-staging":
            (orphan / "preserve").unlink()
            orphan.rmdir()
    module.verify_root(root, catalog, fixture_entries)

# Real OS signals at transaction boundaries preserve the old root byte-for-byte.
# The test injects timing only; it uses the installed helper's actual handler.
for signum in (signal.SIGINT, signal.SIGTERM):
    for point in ("stage-created", "old-renamed", "promoted", "member-written", "root-written"):
        before = fingerprint(root)
        child = os.fork()
        if child == 0:
            signal.signal(signal.SIGINT, module.on_signal)
            signal.signal(signal.SIGTERM, module.on_signal)
            signal.signal(signal.SIGALRM, lambda *_: os._exit(99))
            signal.alarm(10)
            def interrupt():
                os.kill(os.getpid(), signum)
            original_mkdtemp = module.tempfile.mkdtemp
            original_move = module.move_directory
            original_writer = module.write_member_metadata
            original_rebuild = module.rebuild_root_metadata
            def create_stage(*args, **kwargs):
                value = original_mkdtemp(*args, **kwargs)
                if point == "stage-created":
                    interrupt()
                return value
            def move(source, destination):
                original_move(source, destination)
                if point == "old-renamed" and ".backup-" in destination.name:
                    interrupt()
                if point == "promoted" and source.parent.name.startswith("." + model_a + ".stage-"):
                    interrupt()
            def write(*args, **kwargs):
                original_writer(*args, **kwargs)
                if point == "member-written":
                    interrupt()
            def rebuild(*args, **kwargs):
                result = original_rebuild(*args, **kwargs)
                if point == "root-written":
                    interrupt()
                return result
            module.tempfile.mkdtemp = create_stage
            module.move_directory = move
            module.write_member_metadata = write
            module.rebuild_root_metadata = rebuild
            try:
                module.install_entry(root, entry_a, catalog, fixture_entries, archives, True, 0)
            except module.InstallInterrupted as error:
                os._exit(128 + error.signum)
            except BaseException:
                import traceback
                traceback.print_exc()
                os._exit(98)
            os._exit(97)
        _, child_status = os.waitpid(child, 0)
        assert os.WIFEXITED(child_status) and os.WEXITSTATUS(child_status) == 128 + signum, (point, child_status)
        assert fingerprint(root) == before, point
        assert not any(staging_parent.iterdir()), point
        module.verify_root(root, catalog, fixture_entries)
        assert module.install_entry(root, entry_a, catalog, fixture_entries, archives, False, 0) == "verified-existing"

# A cleanup-time parent swap must neither traverse nor delete the outside tree.
race_root = work / "cleanup-race-root"
shutil.copytree(root, race_root)
race_staging = race_root / module.CONTROL_DIR / "staging"
held_staging = work / "held-staging"
outside = work / "cleanup-outside"
outside.mkdir()
(outside / "sentinel").write_text("outside must survive")
original_remove = module.remove_owned_tree
swapped = []
def replace_parent_before_cleanup(path, expected, parent):
    if not swapped:
        race_staging.rename(held_staging)
        race_staging.symlink_to(outside, target_is_directory=True)
        decoy = outside / path.name
        decoy.mkdir()
        (decoy / "sentinel").write_text("do not delete this decoy")
        swapped.append(fingerprint(outside))
    return original_remove(path, expected, parent)
module.remove_owned_tree = replace_parent_before_cleanup
try:
    try:
        module.install_entry(race_root, entry_a, catalog, fixture_entries, archives, True, 0)
    except module.InstallError as error:
        assert "transaction cleanup failed" in str(error), str(error)
    else:
        raise AssertionError("cleanup parent symlink was accepted")
finally:
    module.remove_owned_tree = original_remove
assert swapped and fingerprint(outside) == swapped[0]
assert not (race_root / module.ROOT_READY).exists()
assert any(held_staging.iterdir()), "recovery data was lost"
race_staging.unlink()
held_staging.rename(race_staging)
retained = fingerprint(race_root)
try:
    module.install_entry(race_root, entry_a, catalog, fixture_entries, archives, True, 0)
except module.InstallError as error:
    assert "administrator review" in str(error)
else:
    raise AssertionError("retry removed old recovery data")
assert fingerprint(race_root) == retained
recovered = work / "recovered-new-root"
recovered.mkdir()
assert module.install_entry(recovered, entry_a, catalog, fixture_entries, archives, False, 0) == "installed"
assert module.install_entry(recovered, entry_a, catalog, fixture_entries, archives, False, 0) == "verified-existing"
module.verify_root(recovered, catalog, fixture_entries)

# The global non-blocking lock rejects a concurrent installer.
lock = module.acquire_lock(root)
pid = os.fork()
if pid == 0:
    lock.close()
    try:
        module.acquire_lock(root)
    except module.InstallError:
        os._exit(0)
    os._exit(1)
_, status_code = os.waitpid(pid, 0)
lock.close()
assert os.WIFEXITED(status_code) and os.WEXITSTATUS(status_code) == 0

# Ctrl-C during cleanup invalidates readiness, retains the recovery backup and
# blocks every retry until an administrator inspects/removes the orphan.
# Reinstall the identical pinned archive; a different checksum for the same
# catalog member is intentionally no longer accepted by install preflight.
archive_a.write_bytes(original_archive_a)
replacement = entry_a
fixture_entries[model_a] = replacement
original_rmtree = module.shutil.rmtree
def interrupt_backup_cleanup(path, *args, **kwargs):
    if ".backup-" in Path(path).name:
        raise KeyboardInterrupt("injected backup cleanup interrupt")
    return original_rmtree(path, *args, **kwargs)
module.shutil.rmtree = interrupt_backup_cleanup
try:
    try:
        module.install_entry(root, replacement, catalog, fixture_entries, archives, True, 0)
    except module.InstallError as error:
        assert "transaction cleanup failed" in str(error)
    else:
        raise AssertionError("interrupted backup cleanup was reported as success")
finally:
    module.shutil.rmtree = original_rmtree
assert not root_ready.exists()
recovery_paths = sorted(staging_parent.iterdir())
assert len(recovery_paths) == 1 and ".backup-" in recovery_paths[0].name
try:
    module.verify_root(root, catalog, fixture_entries, thorough=True)
except module.InstallError:
    pass
else:
    raise AssertionError("root remained runtime-ready after incomplete cleanup")
try:
    module.install_entry(root, replacement, catalog, fixture_entries, archives, True, 0)
except module.InstallError as error:
    assert "administrator review" in str(error)
    assert str(recovery_paths[0]) in str(error)
else:
    raise AssertionError("retry ignored retained transaction recovery data")
assert sorted(staging_parent.iterdir()) == recovery_paths
PY
    rm -rf "$tmp"
}

run_model_policy_fixture() {
    tmp="$(mktemp -d /tmp/taf-dorado-model-policy-XXXXXXXX)"
    python3 - "$tmp" <<'PY'
import importlib.machinery
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

work = Path(sys.argv[1])
module = importlib.machinery.SourceFileLoader(
    "dorado_policy_helper", "/usr/local/bin/dorado-download-models"
).load_module()
catalog, entries = module.load_catalog()
entry = entries["rna004_fast@v6.0.0"]
root = work / "models" / "dorado"
root.mkdir(parents=True)
model_root = root / entry.model_id
model_root.mkdir(parents=True)
(model_root / "config.toml").write_text("[synthetic-policy-fixture]\n")
module.set_shared_permissions(model_root)
archive = work / "synthetic-receipt.zip"
archive.write_bytes(b"synthetic policy fixture; not an upstream archive\n")
manifest = module.build_member_manifest(
    entry,
    archive.stat().st_size,
    entry.archive_sha256,
    module.file_inventory(model_root),
    catalog,
)
module.write_member_metadata(root, entry.model_id, manifest)
module.rebuild_root_metadata(root, catalog, entries, thorough=True)

def run_wrapper():
    environment = os.environ.copy()
    environment["TAFFISH_DORADO_SMOKE_MODEL_ROOT"] = str(root)
    return subprocess.run(
        ["/usr/local/bin/dorado", "--version"],
        env=environment,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )

def expect_rejected(label):
    result = run_wrapper()
    if result.returncode == 0:
        raise AssertionError(f"policy launcher accepted {label}")
    if "refusing an invalid prepared model root" not in result.stderr:
        raise AssertionError(f"policy launcher did not identify invalid root: {label}")

result = run_wrapper()
assert result.returncode == 0 and "2.2.0+645d4e4" in result.stdout

root_ready = root / module.ROOT_READY
saved_ready = root_ready.read_bytes()
ready = json.loads(saved_ready)
ready["schema"] = "garbage"
module.atomic_write(root_ready, module.json_bytes(ready))
expect_rejected("garbage root ready schema")
module.atomic_write(root_ready, saved_ready)

member_manifest, member_ready = module.control_paths(root, entry.model_id)
saved_member_manifest = member_manifest.read_bytes()
saved_member_ready = member_ready.read_bytes()
tampered = json.loads(saved_member_manifest)
tampered["archive_sha256"] = "0" * 64
module.atomic_write(member_manifest, module.json_bytes(tampered))
member_ready_value = json.loads(saved_member_ready)
member_ready_value["manifest_sha256"] = module.sha256(member_manifest)
module.atomic_write(member_ready, module.json_bytes(member_ready_value))
expect_rejected("catalog-mismatched member archive")
module.atomic_write(member_manifest, saved_member_manifest)
module.atomic_write(member_ready, saved_member_ready)

inventory = root / module.ROOT_INVENTORY
saved_inventory = inventory.read_bytes()
inventory.write_bytes(saved_inventory + b"untracked@v1\t" + b"0" * 64 + b"\t1\t1\n")
ready = json.loads(saved_ready)
ready["inventory_sha256"] = module.sha256(inventory)
module.atomic_write(root_ready, module.json_bytes(ready))
expect_rejected("self-consistent but untracked inventory")
module.atomic_write(inventory, saved_inventory)
module.atomic_write(root_ready, saved_ready)

config = model_root / "config.toml"
saved_config = config.read_bytes()
config.unlink()
expect_rejected("empty model directory")
config.write_bytes(saved_config)
module.set_shared_permissions(model_root)
module.verify_root(root, catalog, entries, thorough=True)
shutil.rmtree(root)
PY
    rm -rf "$tmp"
}

case "$mode" in
    help)
        run_help
        ;;
    licences)
        run_licences
        ;;
    trim)
        run_trim
        ;;
    aligner)
        run_aligner
        ;;
    model-contract)
        run_model_contract
        ;;
    model-fixture)
        run_model_fixture
        ;;
    model-policy)
        run_model_policy_fixture
        ;;
    all)
        run_help
        run_licences
        run_model_contract
        run_model_fixture
        run_model_policy_fixture
        run_trim
        run_aligner
        ;;
    *)
        echo "usage: dorado-smoke.sh [help|licences|model-contract|model-fixture|model-policy|trim|aligner|all]" >&2
        exit 2
        ;;
esac
printf 'DORADO_SMOKE_PASS mode=%s\n' "$mode"
