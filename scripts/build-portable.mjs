#!/usr/bin/env node
// Builds portable/ from skills/: the same skills, in plain Agent Skills format
// (https://agentskills.io) for tools other than Claude Code (Codex, Cursor,
// OpenCode, GitHub Copilot, Gemini CLI, ZCode, ...).
//
//   node scripts/build-portable.mjs          rebuild portable/
//   node scripts/build-portable.mjs --check  exit 1 if portable/ is stale
//
// Changes made for portability:
//   - folders and `name:` get a `jod-` prefix (generic names like `task` would clash)
//   - links follow the renamed folders; commands stay `/jod:<skill>` in the text, and each
//     description says so, because a skill's own name may not contain ":" (Agent Skills spec)
//   - Claude Code-only syntax is rewritten: `$ARGUMENTS`, inline !`cmd` context,
//     and the `argument-hint` / `user-invocable` frontmatter keys
//   - opencode/jod.js and gemini/jod/*.toml register real `/jod:<skill>` commands in the
//     two tools known to allow that name
import { readdirSync, readFileSync, writeFileSync, mkdirSync, rmSync, statSync, existsSync } from 'node:fs'
import { join, dirname, relative } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '..')
const src = join(root, 'skills')
const out = join(root, 'portable')
const isCheck = process.argv.includes('--check')

const skills = readdirSync(src).filter((d) => statSync(join(src, d)).isDirectory())

function transform(text) {
  let t = text.replace(/\r\n/g, '\n')
  // frontmatter
  t = t.replace(/^---\n([\s\S]*?)\n---\n/, (_, fm) => {
    const lines = fm
      .split('\n')
      .filter((l) => !/^(argument-hint|user-invocable|disable-model-invocation):/.test(l))
      .map((l) => l.replace(/^name: (\S+)$/, (_m, n) => `name: jod-${n}`))
    return `---\n${lines.join('\n')}\n---\n`
  })
  // commands and cross-skill links
  for (const s of skills) {
    t = t.replaceAll(`../${s}/`, `../jod-${s}/`)
  }
  // ${CLAUDE_SKILL_DIR} exists only in Claude Code
  t = t.replaceAll('"${CLAUDE_SKILL_DIR}/../jod-engineering/scripts/jod.sh"', '"<folder of the jod-engineering skill>/scripts/jod.sh"')
  // references to a skill by name, e.g. "the `engineering` skill", "(`engineering` §2)"
  for (const s of skills) t = t.replaceAll('`' + s + '` skill', '`jod-' + s + '` skill').replaceAll('`' + s + '` §', '`jod-' + s + '` §')
  // Claude Code-only syntax
  t = t.replace(/Arguments: `\$ARGUMENTS`/g, "Arguments: the user's request")
  t = t.replace(/Bug report: `\$ARGUMENTS`/g, "Bug report: the user's description")
  t = t.replace(/Options: `\$ARGUMENTS`/g, 'Options: from the request')
  t = t.replace(/Scope: `\$ARGUMENTS`/g, 'Scope: from the request')
  t = t.replace(/`\$ARGUMENTS`/g, "the user's request")
  t = t.replace(/!`([^`]+)`/g, 'run `$1`')
  // Claude Code's question tool: other tools just ask in chat
  t = t.replace(/ask with AskUserQuestion \(multi-select\)/g, 'ask the user (they can pick several)')
  t = t.replace(/ask with AskUserQuestion/g, 'ask the user')
  t = t.replace(/ask one AskUserQuestion:/g, 'ask one question:')
  t = t.replace(/Use AskUserQuestion:/g, 'Ask the user:')
  t = t.replace(/AskUserQuestion/g, 'a question to the user')
  // Tool-specific examples that mean nothing in other tools
  t = t.replace('Only when the tool can start subagents (Claude Code: the Agent tool).', 'Only when the tool can start subagents.')
  t = t.replace("the agent types the tool lists (Claude Code: the Agent tool's list, which includes `.claude/agents/`, `~/.claude/agents/` and plugin agents)", "the agent types the tool lists")
  t = t.replace("(the tool can start subagents, like Claude Code's Agent tool)", '(the tool can start subagents)')
  t = t.replace("(Claude Code: the Agent tool's `model`)", "(the tool's subagent model option)")
  t = t.replace('<Claude may start: commands, ports>', '<the agent may start: commands, ports>')
  // Claude Code permission settings: only where the tool has an equivalent
  t = t.replace(
    'Then offer the hard guards as ready `.claude/settings.json` snippets.',
    "Then, if this tool has a permissions or hooks config (Claude Code's is `.claude/settings.json`), offer the hard guards as ready snippets for it; otherwise skip this.",
  )
  return t
}

function walk(dir) {
  return readdirSync(dir).flatMap((f) => {
    const p = join(dir, f)
    return statSync(p).isDirectory() ? walk(p) : [p]
  })
}

// Skill lint (Agent Skills spec + skill-creator guidance). Any problem fails the build.
//   - frontmatter parses: an unquoted value containing ": " or " #" breaks YAML, and the
//     skill then loads with no metadata at all (silently). Quote such values.
//   - name and description present; name matches the folder, lowercase-hyphen, <= 64 chars
//   - description <= 1024 chars (the spec's limit; it is the trigger, so it must fit)
//   - no `when_to_use`: it is Claude Code-only, so portable/ would lose it; put it in description
//   - SKILL.md body under 500 lines; longer guides go in references/
//   - a reference file over 300 lines needs a table of contents
//   - every relative Markdown link points at a file that exists
const problems = []
const isEval = (rel) => rel.split(/[\\/]/)[0] === 'evals'
for (const s of skills) {
  const text = readFileSync(join(src, s, 'SKILL.md'), 'utf8').replace(/\r\n/g, '\n')
  const fm = text.match(/^---\n([\s\S]*?)\n---\n/)
  if (!fm) { problems.push(`${s}/SKILL.md: missing frontmatter`); continue }
  const meta = {}
  for (const line of fm[1].split('\n')) {
    const m = line.match(/^([\w-]+): (.*)$/)
    if (!m) continue
    const v = m[2]
    meta[m[1]] = v.replace(/^"(.*)"$/, '$1').replace(/\\"/g, '"')
    if (/^["']/.test(v)) continue
    if (v.includes(': ') || v.includes(' #') || /^[&*!|>%@`{[]/.test(v)) problems.push(`${s}/SKILL.md: quote the value of "${m[1]}"`)
  }
  if (!meta.name || !meta.description) problems.push(`${s}/SKILL.md: needs name and description`)
  if (meta.name && meta.name !== s) problems.push(`${s}/SKILL.md: name "${meta.name}" must match the folder name`)
  if (meta.name && !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(meta.name)) problems.push(`${s}/SKILL.md: name must be lowercase letters, digits and hyphens`)
  if (meta.name && meta.name.length > 60) problems.push(`${s}/SKILL.md: name too long once prefixed with jod-`)
  if ('when_to_use' in meta) problems.push(`${s}/SKILL.md: move when_to_use into description (other tools ignore it)`)
  if (meta.description && meta.description.length > 1024) problems.push(`${s}/SKILL.md: description is ${meta.description.length} chars (max 1024)`)
  const lines = text.split('\n').length
  if (lines > 500) problems.push(`${s}/SKILL.md: ${lines} lines (keep under 500; move detail to references/)`)

  for (const file of walk(join(src, s))) {
    const rel = relative(join(src, s), file)
    if (!file.endsWith('.md') || isEval(rel)) continue
    const body = readFileSync(file, 'utf8')
    if (rel.startsWith('references') && body.split('\n').length > 300 && !/^#+ (Contents|Table of contents)/im.test(body))
      problems.push(`${s}/${rel}: over 300 lines; add a "## Contents" section`)
    for (const [, target] of body.matchAll(/\]\(([^)#\s]+)(?:#[^)]*)?\)/g)) {
      if (/^[a-z]+:/i.test(target)) continue // http:, mailto:
      if (!existsSync(join(dirname(file), target))) problems.push(`${s}/${rel}: broken link ${target}`)
    }
  }
}

// Release lint: one version everywhere, and no renamed command left in the docs.
//   - plugin.json's version, the README badge and the newest CHANGELOG heading agree
//   - renamed commands (/jod:setup → /jod:init, /jod:commit → /jod:land) appear only in the
//     CHANGELOG (history) and in their own alias skills, which stay until 2.1
const renamed = { setup: 'init', commit: 'land' }
const version = JSON.parse(readFileSync(join(root, '.claude-plugin', 'plugin.json'), 'utf8')).version
const readme = readFileSync(join(root, 'README.md'), 'utf8')
const badge = readme.match(/badge\/version-([\d.]+)-/)?.[1]
const changelog = readFileSync(join(root, 'CHANGELOG.md'), 'utf8').match(/^## (\d+\.\d+\.\d+)/m)?.[1]
if (badge !== version) problems.push(`README.md: version badge ${badge} ≠ plugin.json ${version}`)
if (changelog !== version) problems.push(`CHANGELOG.md: newest entry ${changelog} ≠ plugin.json ${version}`)
const docs = [join(root, 'README.md'), join(root, 'CONTRIBUTING.md'), join(root, 'install.sh'), join(root, 'install.ps1'),
  ...walk(join(root, 'examples')), ...skills.filter((s) => !(s in renamed)).flatMap((s) => walk(join(src, s)))]
for (const file of docs.filter((f) => /\.(md|sh|ps1|ya?ml)$/.test(f))) {
  // a line announcing the rename ("… is now /jod:init") is allowed
  const body = readFileSync(file, 'utf8').split('\n').filter((l) => !/ is now `?\/jod:/.test(l)).join('\n')
  for (const [old, now] of Object.entries(renamed))
    if (new RegExp(`/jod[:-]${old}\\b|jod-${old}\\b`).test(body)) problems.push(`${relative(root, file)}: /jod:${old} is now /jod:${now}`)
}

// evals/ are for developing jod (skill-creator / `claude plugin eval`), not for users.
const files = new Map()
for (const s of skills) {
  for (const file of walk(join(src, s))) {
    const rel = relative(join(src, s), file)
    if (isEval(rel)) continue
    files.set(join(out, `jod-${s}`, rel), transform(readFileSync(file, 'utf8')))
  }
}

// Real /jod:<skill> commands. A SKILL.md is loaded by the model on demand, so in these
// tools a typed /jod:land would otherwise be plain text.
const commandSkills = skills.filter((s) => s !== 'engineering')
for (const s of commandSkills) {
  const file = join(out, `jod-${s}`, 'SKILL.md')
  const hint = ` Also when the user types /jod:${s}.`
  const text = files.get(file).replace(/^description: (.*?)("?)$/m, (_, d, q) => `description: ${d}${hint}${q}`)
  files.set(file, text)
  const description = text.match(/^description: (.*)$/m)[1].replace(/^"(.*)"$/, '$1').replace(/\\"/g, '"')
  if (description.length > 1024) problems.push(`${s}/SKILL.md: description is ${description.length} chars with the command hint (max 1024)`)
  // OpenCode 1 expands these inside a command template
  if (/!`|\$(ARGUMENTS|\d)/.test(text)) problems.push(`${s}/SKILL.md: a command template cannot contain a !\` block, $ARGUMENTS or $1`)
  files.set(join(out, 'gemini', 'jod', `${s}.toml`), [
    `description = ${JSON.stringify(description.replace(hint, ''))}`,
    `prompt = ${JSON.stringify(`The user typed /jod:${s}. Activate the jod-${s} skill and follow it exactly and in order, without skipping a phase.\n\nArguments: {{args}}`)}`,
    '',
  ].join('\n'))
}
files.set(join(out, 'opencode', 'jod.js'), readFileSync(join(root, 'scripts', 'opencode-plugin.js'), 'utf8').replace(/\r\n/g, '\n'))

// A short orientation file for people browsing portable/ instead of the source skills.
files.set(join(out, 'README.md'), `# Portable jod skills

Generated from \`skills/\` by \`node scripts/build-portable.mjs\`. Do not edit these files by hand: change the source skill and rebuild.

- Install into a project (recommended): \`bash install.sh --project opencode\` (or \`install.ps1 -Targets opencode -Project\`) from a jod checkout; other targets are listed in \`install.sh\`.
- Install globally: \`bash install.sh all\`.
- Update installed copies: rerun the installer. It replaces each \`jod-*\` skill folder.
- \`opencode/jod.js\` is a small OpenCode plugin that adds the \`/jod:task\`-style commands. The \`opencode\` target installs it into \`.opencode/plugins/\` (or \`~/.config/opencode/plugins/\` globally).
- \`gemini/jod/\` holds the same commands for Gemini CLI; the \`gemini\` target installs them into \`.gemini/commands/jod/\`.
- Use \`--commands-only\` when the skills are already installed elsewhere.

See \`jod-engineering/references/branches.md\` for the branch map and which command uses each branch.
`)

if (problems.length) {
  console.error('Skill problems:\n  ' + problems.join('\n  '))
  process.exit(1)
}

if (isCheck) {
  const stale = [...files].filter(([p, c]) => !existsSync(p) || readFileSync(p, 'utf8').replace(/\r\n/g, '\n') !== c)
  const expected = new Set(files.keys())
  const extra = existsSync(out) ? walk(out).filter((p) => !expected.has(p)) : []
  if (stale.length || extra.length) {
    console.error('portable/ is out of date. Run: node scripts/build-portable.mjs')
    for (const [p] of stale) console.error('  stale:', relative(root, p))
    for (const p of extra) console.error('  extra:', relative(root, p))
    process.exit(1)
  }
  console.log(`portable/ is up to date (${files.size} files)`)
} else {
  rmSync(out, { recursive: true, force: true })
  for (const [p, c] of files) {
    mkdirSync(dirname(p), { recursive: true })
    writeFileSync(p, c)
  }
  console.log(`built portable/ (${skills.length} skills, ${files.size} files)`)
}
