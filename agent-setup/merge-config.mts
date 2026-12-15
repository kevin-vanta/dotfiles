import { readFileSync, writeFileSync, existsSync, renameSync, unlinkSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";
import { parse, stringify, TomlDate, type TomlTable, type TomlValue } from "smol-toml";

function isTable(value: unknown): value is TomlTable {
  return typeof value === "object" && value !== null && !Array.isArray(value) && !(value instanceof TomlDate);
}

function merge(local: TomlTable, defaults: TomlTable) {
  for (const [key, value] of Object.entries(defaults)) {
    if (["__proto__", "constructor", "prototype"].includes(key)) throw new Error("Invalid key");
    const current = local[key];
    if (isTable(current) && isTable(value)) {
      merge(current, value);
    } else {
      local[key] = value;
    }
  }
}

function skillPath(entry: TomlValue) {
  if (!isTable(entry) || typeof entry.path !== "string") throw new Error("Expected a skill path");
  return entry.path;
}

const [, , template, file] = process.argv;
const defaults = parse(readFileSync(template, "utf8"));
const original = existsSync(file) ? readFileSync(file, "utf8") : "";
const local = parse(original);
const skills = isTable(defaults.skills) ? defaults.skills.config : undefined;
const installed = isTable(local.skills) ? local.skills.config : undefined;
if (Array.isArray(skills) && Array.isArray(installed)) {
  const managed = new Set(skills.map(skillPath));
  skills.push(...installed.filter(entry => !managed.has(skillPath(entry))));
}
merge(local, defaults);
if (!isDeepStrictEqual(local, parse(original))) {
  const result = stringify(local);
  if (!isDeepStrictEqual(local, parse(result))) throw new Error("TOML round-trip failed");
  const temp = file + ".tmp-" + process.pid;
  writeFileSync(temp, result, { mode: 0o600, flag: "wx" });
  try {
    if ((existsSync(file) ? readFileSync(file, "utf8") : "") !== original) {
      throw new Error("Codex updated config.toml during setup, retry setup-agents");
    }
    renameSync(temp, file);
  } finally {
    if (existsSync(temp)) unlinkSync(temp);
  }
}
