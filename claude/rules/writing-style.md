# Writing Style

Applies to any text the user will send or publish: Jira/Asana stories, emails, team messages, client notes. Spanish unless the user writes in English.

## General

- Narrative prose in flowing paragraphs. Never labeled blocks like "Investigación:", "Causa:", "Impacto:".
- Short. Explain a technical point in one or two sentences; the user cuts long paragraphs.
- Put the real operational risk before the measures. In incident write-ups it goes after the cause is explained, never in the opening line.
- Assertive and to the point (since 2026-11-30, replaces the old storytelling rule): state the problem in a few sentences (what happens, why, what it hurts), then go straight to the request or the fix. No investigation narrative, no "how we found it" beyond one clause, no background the reader doesn't need to act. Cause still goes before effect.
- Drop sentences that only reassure and ask nothing ("en S3 no se acumulan copias"). "No impact" fits in a short clause ("así que no hay impacto en los cobros").
- Keep it short: an incident write-up fits in about 300 words; status updates and replies in less.
- Don't state guesses as facts. If something is only inferred (whose files these are, from their names), write "parecen" and say it's unknown.
- Quantify limits so nothing sounds open-ended ("pueden quedar frenadas hasta 30 minutos", not "mientras dure").
- When the user already wrote the situation for their team, reuse its facts and key phrases ("El problema es que...", "Como primera medida..."), raise the register, drop informal bits and internal details, and condense.
- One blank line between paragraphs, none between bullet items.
- Bullets only for concrete actions or measures.
- Reference data (file names, folders, IDs) goes at the very end, after the body.
- Don't name a suspect for a mistake or a manual action; say "puede que otro servicio o alguien lo haya hecho manualmente".
- Don't raise concerns the user's team already accepts as normal (e.g. card numbers in payment files when every file has them). Frame impact as what actually hurts: wasted resources, blocked processes, delays.
- Write "El objetivo es/de esta tarea es...", never "La idea...". Write "Para lograrlo, proponemos...", never "Como enfoque...".

## Stories (Jira/Asana)

- First person plural, direct: problem, cause, what we'll do. "Nos reportaron..." / "Confirmamos..." only as a short opener, not a step-by-step investigation log.

## Emails

Every email follows the `/email` skill (form, tone, structure per type, review checklist) and is drafted by the `email-writer` agent. Project specifics live in each repo's `.vscode/docs/correos.md`. The general rules above still apply; where they differ for emails (blank lines, markdown), `/email` wins.

## Team messages (chat/Slack to the dev team)

- Open casually ("Buenas, como les fui adelantando...") and go straight to the problem.
- Name people informally (@handle, surname).
- "pudimos ver" for joint work; first person for own opinions and offers ("me preocupa", "puedo preparar").
- Close with an offer: "Si les parece bien puedo preparar un correo para...".
- Write like the user, not like a report. Model (2026-12-17): "Buenas, ayer estuve en reunión con Marta hasta las 12 más o menos. Hicimos una revisión completa de las configuraciones de AWS y, en base a eso, estuve haciendo unos ajustes al código. Enviamos un correo a Luis y a Sofía con todos los avances hasta la fecha, los permisos que necesitaríamos de ellos para los pases durante el freeze y un detalle de todos los cambios en AWS para el cliente."
- Short: two or three plain paragraphs. Say what was done and what comes next, in everyday words. No branch names, variables, IDs, commit hashes, labels in bold or bullet lists.
- The team knows nothing of what the user did that day: no assumed context, but no technical detail either. One clause of why at most.
- Only facts that happened. Never say something was deployed, tested in an environment or sent unless the user said so; "preparamos", "dejamos listo" when it is only prepared.
