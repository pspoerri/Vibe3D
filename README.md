# Vibe3D

**Prompt a parametric 3D model - with your own tokens.**

You describe a part. The model writes OpenSCAD, your browser compiles it, and you get a mesh you
can orbit and export as STL, 3MF or OBJ. You can also write the OpenSCAD yourself, or drag the
sliders that the source's parameters produce. Neither of those costs anything.

OpenSCAD is the prompting language on purpose. It has roughly 25× the public corpus of any
alternative, so a model writes it fluently without examples. It is also code you can read, edit
and diff, where a mesh is something you can only accept or reject.

Everything runs in the browser, and there is no backend. The kernel is OpenSCAD compiled to
WebAssembly and the renderer is three.js. The only thing that leaves your machine is the chat
request to the model host you configured.

**Live: <https://vibe3d.spoerri.dev/>**

[![A potted Monstera modelled in Vibe3D: parameter sliders, the 3D viewport and the chat](public/og.png)][monstera]

The Monstera in the picture is a share link: [open it in the app][monstera].

Design: [docs/design.md](docs/design.md) · Plans: [docs/superpowers/plans](docs/superpowers/plans)

## Quick start

1. Open the app and type what you want to print. Say what it is for, which dimensions matter and
   what it mates with.
2. Your first message asks for a key. Click **Connect OpenRouter**, or paste a key.
3. Orbit the result, drag its sliders on the **Parameters** tab and ask for changes. Then
   **Export** a 3MF for your slicer.

**Help** in the top bar opens the manual. The sections below cover the same ground in more detail.

## Bring your own tokens

The model runs on your key. The first message you send without a key asks for one. **Settings**,
at the top of the chat, offers the same two tabs:

- **OpenRouter**: **Connect OpenRouter** runs an OAuth PKCE flow and mints a key scoped to this
  app. You can revoke that key without touching the rest of your account. You can also paste a
  key you already have, your own or a shared one. **Disconnect** forgets the key in this browser.
- **Local server**: this tab takes the base URL of any OpenAI-compatible server (Ollama, LM
  Studio, vLLM) and an optional key.

Each host's key is stored separately in this browser's `localStorage`: `vibe3d.key` for
OpenRouter and `vibe3d.key.other` for a local server. A key is sent to exactly one place, its own
host. You can revoke an OpenRouter key at any time at <https://openrouter.ai/settings/keys>, and
the settings panel links to the specific key. **This app cannot set a spend cap.** You have to
set one yourself in your OpenRouter settings. The chat's header shows what the session has cost
so far, at the model's list price.

Any script running on the page could read the key. That is inherent to browser storage, not a
choice this app made. The mitigation is a strict Content-Security-Policy whose `connect-src`
allows only OpenRouter, together with a short dependency list. The same allowlist means that
only OpenRouter works as a host in a build, the deployed one included. Run `pnpm dev` to use a
local server.

**Stop** aborts the request, but it does not stop billing everywhere. OpenAI, Anthropic, DeepSeek
and xAI stop charging when the request is aborted. Google, Groq and Mistral bill the whole
completion once it starts.

## Units

The source, the kernel and the exported file are always in millimetres, because that is what
OpenSCAD uses. The mm/in toggle in the viewport, which is also **Units** in Settings, changes the
readout. It also tells the model how to read your dimensions: in imperial, "a two inch knob"
becomes 50.8 mm in the source.

## Examples, colour and names

The start window offers three example models from [`src/examples`](src/examples): a mounting
plate, a potted plant and a Biergarten sign. Each is a plain `.scad` file that also opens in
desktop OpenSCAD. A link can open an example directly as a new document. Add
`#example=mounting-plate`, `#example=potted-plant` or `#example=biergarten-sign` to the app's
URL.

The viewport shows the colours that `color()` sets in the source. They apply per face and survive
unions and differences.

A document is named after your first prompt while the model works. After that it takes the title
comment that the model writes on the first line of the file. **Rename** fixes a title of your
own.

## Parts and imported meshes

Every top-level statement in the source is its own part. The parts are shown together, and the
viewport's readout counts them. The 3MF carries each part as a separate object with its
`color()`, so the slicer sees a box and its lid as two things. The model is told to lay parts out
side by side on the plate and never to let two top-level statements overlap. A single solid keeps
its union inside a module.

The source keeps each part between `// ---- PART 1 ----` and `// ---- PART 1 END ----` markers,
with one top-level call per section. Part 1 in the viewport is therefore PART 1 in the source,
and the model can replace one section without touching the rest. After a compile, the chat notes
any section with no top-level call, any call outside every section, and any module that nothing
calls.

Click a part in the viewport to select it. The next message you send starts with that part's
number, bounding box and colour, so "make this 2 mm taller" means the part you clicked.

You can bring meshes you already have. **Import STL, OBJ, 3MF or OFF** on the **Parameters** tab
takes a file, and the kernel reads and measures it. The mesh is placed in the source as a new
PART with `import("name.stl")`, so it shows at once. The model sees the list of files with each one's bounding box and places it by those
numbers. The files are stored with the document in this browser and are included in the project
file.

**Construction geometry** is reference geometry that must not print, such as the shelf a bracket
hangs on or the box a lid must fit. It goes in a `// ---- CONSTRUCTION ----` section, and every
statement in it starts with OpenSCAD's `%` modifier. It appears as a translucent blue ghost in
the viewport and in the model's own looks. It is never in the readout, the exports or a print.
The chat notes any construction statement that is missing its `%`.

**Sketch** turns the viewport into a sketchpad. Drag to draw in red, then click **Attach to
message** to add the marked-up view to your next message. The model reads the strokes as "here",
and your words say what to change.

## Libraries

BOSL2 is installed. `include <BOSL2/std.scad>` at the top of a file provides `cuboid()` with
rounding and chamfers, `cyl()`, `tube()`, anchors and attachments. `threading.scad`, `gears.scad`
and `screws.scad` add threads, gears and screw holes. The model is told to use BOSL2 for fillets,
threads and gears, and a `bosl2` skill lists the calls.

The library is written into the kernel only for a source that names it, so a plain part pays
nothing. It is fetched from GitHub at a pinned commit when you install, and again before a build
if it is missing. To update it, change the pin in `scripts/fetch-bosl2.mjs`.

## Local skill

The local skill offers the same loop to a model that runs on your machine, such as Claude Code or
anything else that reads a `SKILL.md` and runs shell commands. `pnpm build:skill` writes a
self-contained directory to `dist/skill`. Copy it to wherever your skills live, for example with
`cp -r dist/skill ~/.claude/skills/vibe3d`, or into a sandbox. It needs only `bun`, plus Chrome
or Chromium for renders.

| Command | What it does |
|---|---|
| `vibe3d check` | Prints the measured report and the app's checks. |
| `vibe3d look` | Renders a named view, a cut or a before/after composite. |
| `vibe3d export` | Writes a 3MF, STL or OBJ. |
| `vibe3d prompt` | Prints the modelling rules the app gives its own model. |

The skill's `SKILL.md` describes the loop. The skill's tests run with `pnpm test`. Their render
cases are skipped unless `bun` is on PATH and Chrome is found.

## Partial updates

For a small change to a large file, the model does not have to rewrite the source. It can reply
with an edit block, which replaces only the lines it quotes. It can also reply with a part block,
which replaces one whole PART section or one whole module by name.

An edit has to match exactly one place. A part block has to name an existing section, the next
free number to add a section, or a module. An unknown module name adds that module. A block that
breaks these rules is reported back to the model like a compile error and costs it one repair
attempt. Nothing is ever applied half-way.

## Reference images

Paste an image into the composer, or pick one with the button beside it. A message can carry up
to four. Images convey layout, proportion and intent, but **the dimensions still have to come
from your words**, because models read sizes off pixels badly. The model dropdown marks which
models can read an image at all.

An image is sent with every model call of the turn you attach it to, including that turn's
repairs and looks. It is not sent with any later turn. Of the app's own renders, only the newest
one of a turn is sent. Images are not saved. The conversation is saved without them.

## Thinking, and checking its work

**Thinking** is set under the composer and in Settings. At **Off**, or `/think off`, a message is
one model call. The reply is compiled, repaired if necessary, and committed.

The failure that actually happens is valid code of the wrong shape. At **Low**, **Medium** or
**High**, every source that compiles is therefore checked before the turn commits. The level is
also the reasoning effort the model is asked for, and a model starts at High. For each check the
model receives:

- **A measured report**: bounding box, volume, part count, genus, overhang share, whether the
  part fits the bed, and what was added and removed compared with the part that was on screen.
- **The app's own verdicts on the mechanics**: whether the part rests on the plate, has one solid
  per PART, has no sealed voids, is watertight, has acceptable overhangs, fits the bed, and has
  its lettering in its own colour.
- **A before/after render**, green over magenta, for models that can read an image.

The model answers a few yes/no questions about your request from those numbers. It may correct
itself, ask for another angle or a cut through the part, and look again, until it says the part
is right.

A status line under the transcript says what the model is doing, for example `look 2 · rendering
front view, cut at z = 12 mm`. The reports and pictures are collected in one **Checked its work**
card per turn. Each turn ends in a card that names the version it made and its size. **Changes**
on that card opens the version in History. Only **Stop** interrupts a turn, and it keeps the last
version that compiled.

## Viewport tools

The dock at the foot of the viewport holds **Select**, **Measure**, **Section** and **Sketch**.
The active tool's options appear above it.

- **Section** cuts the part open along X, Y or Z with a slider, so you can see a pocket or a wall
  thickness.
- **Measure** takes two clicks on the part and shows the distance with its axis deltas.
- **Export** offers 3MF, STL or OBJ, for the whole model or the part you clicked, and says
  whether it fits your printer. It also offers the project file, which is the only choice while
  nothing has compiled yet.

You choose the printer under **Printer** in Settings, either a preset or your own build volume.
The plate outline follows it, and the model is told when the part does not fit.

## Versions

Every model turn, every **Save version** and every successful compile of your own edits becomes a
version of the document. Nothing is ever deleted. **History**, the version pill beside the
document's name, lists the versions with what each one changed, and offers **Restore** and
**Full diff**. `/undo` steps back one version. A change made from an older version becomes the
next version.

The start window opens an **Empty document** or a `.scad` file (**Open .scad file**) on the
code. New, Rename, Delete and the project file are in the menu under the document's name. **Share**
copies a link that contains the source, and opening the link creates a new document.

Documents, their versions and their conversations are stored in this browser's IndexedDB.
**Export project**, in the document menu or as **Project** in **Export**, writes one `.json`
file that you can keep or import anywhere. It never contains the key.

## Layout and help

The edit pane holds **Parameters** and **Code** as two tabs. It starts closed for a new user,
resizes when you drag its edge, and stays as you left it. The chat pane resizes from the
browser's own grip at its bottom corner, and the viewport takes the remaining space. On a phone
the three panes become full-height tabs: Model, Chat and Edit.

**Help** in the top bar lists the chat commands on hover and opens the manual on click. `/help`
prints the same list in the transcript.

## Licensing

Vibe3D is licensed under GPL-3.0-or-later, which is compatible with everything it bundles:

- The OpenSCAD WebAssembly build is GPL-2.0-or-later and links Manifold (Apache-2.0).
- The Liberation fonts for `text()`, and Instrument Sans and IBM Plex Mono for the interface, are
  all SIL OFL 1.1. Their licences are in `src/fonts`.
- The build fetches the BOSL2 library (BSD-2-Clause).

OpenSCAD is © the OpenSCAD developers, <https://openscad.org/>.

## Development

    pnpm install
    pnpm dev

    pnpm test    # unit tests, node env
    pnpm e2e     # Playwright, against the real built artifact
    pnpm build   # type-check + production build

    OPENROUTER_API_KEY=sk-or-… pnpm eval   # the harness against a real model, ten parts, under Node
    EVAL_MODEL=anthropic/claude-sonnet-5 EVAL_THINKING=off EVAL_ONLY=knob pnpm eval

[monstera]: https://vibe3d.spoerri.dev/#s=1Ttrj-M2kt_9K-omt4HcLXsk-dEeN7zBJBMcDujs5pIc9tEwDFqibU3LlJaiptt9mPvthyo-RMnuniSHxeHmQ49FFovFYr1Jvn0LP5ZK8QyOpagVlwyqggk1GLylHlBlBWWjuIQsZ0eOP4LjcTioSrXJYAU3yS24f2_fwv10tkyWcRStLYYDz_cH1Y46wApmi96oCY5azGjQB56Wkqn8E4dPXKo8ZQXsikbxGkoBVakgiGBXSqiPZakOGqvMtzWsIIluPazRMllOEkJ6x9knXkMuoCgfuYSCnbgc0O9NoftWMLt19Czj5U1vYFNVbiD9fn3gj8hHu3q2LT9xol3mR8ML7N-Y_hXEs_mtRhFH0XK2TAwL7zjbQZ0_czg2hcqrIke6Odtt6pQVHEeOIzd9NL5ZRuNotozHk3b4tmAZB3XI0wfB61rPTzioDfk2njsc8XixjMbJcjrWFPys-BG2rOY9EagVP5IMTMftdhIPxhEhmI_NhpaP4pHJDHBKyGRZVsDEvuAQZHw_HFDLRresYNpSkkyXyXI-XQ8G_7oT2LW4JcEcjUYj-PH9T79ATL-x7T8alqHUpPAtf865hKrMif9FxeVg14hU5aWALX9OgioKoYpDqJIQ1BBWA4AghhH-vvJ-VRFcQ9JpUtgcwzX9oI9Ek_Rds_0VU086U1cTN33BVdDgXtJEA4DmqrlqLA0T_Lhyc-On0p8JkmI_JpqUn0ktasUrQwKkBTtWPANVwn0UQrxuiaodcMCjEHgcwlNLEgrmkT0FUQjHXARxCMETjIBHQ3gLAY_17-EQKbYcCSYwIq6poWWN_MTN5teN3LGUw9-NYiyByfTAa6iVLMW-OEFmhYUVpdjD34CJDLLyyGtgqSzrGv7aUk8y_Bw8hXAKQW4QF_6fNpVewyg4wRWciFokSYMMYYTruMKVug4co-n9wHkFaSkzpjgEB86kGtUHVvFsCMkH-MEayowXeZqXNdNLKxtV5ILDY64OsGuKAnWGFVCUW173SDawmyQL7kIQZLharg-M_H9L4-tcNDXUj5xXudjDlqUPkAtVgiwbkfEMiELgTNYhqAMXSAlu9VaWLDPmbsuL4kR4WQQrtBMRLvsuBIjGUYQ_16Huj3V_HOv-UTSOb_z-RPdPZm3_zO-f6P7pzOGPp14_rosII5IgbeQnXJaWw-IETYW0qwPXWsSzluGs4k8QfBeDYmLPhQKmgE2GhHaLy2ITPcfWrGHW0jCdeDRszRqSG9e_8HmwNWvQjAkBTazfLzdF-QgIg24oyAkaliBgBPF6qDWdRSGwOASWhEgY5PAWxNBhOOT7wwUM6yGZUcKwjULYxiFskxC2ZxjIb8AK0lKkTAVEU2gQDzVMwXcKenQWXAQ0dkhquoRRDEuI1kO4H1H7fb6-j9YhuI94vV4PAJDPdi7sCgm90ZnkA-y44LWSrLNlpBmkEZJlOVO41Ucm97lAya6KXNXwNeRCcAnlJ3T0FgvqCj_xenAss6bgLj7ZkAJpxTkycdoYLCtQsuEhsCzb4DhYwY4VNR_Cfw2Q37lARkTjKH6HO3lLjagp1DhJ2kaVVwZyrhsHJLVkFgRTjWQouDsmxKXV3Nd5xkN42uQihBP9rYuy4shCR6pP-DdwT5t1D3GIyrIwQodu3KlYNDfbbqFuZhYq8RWtBzV3UJ46TpIe1NRBzT2FWVioUZ-uOGrpSnpQLV2TqKWrj6ula9ZCTeY9qKmbcf7OQc0S5OQali-yTZsbbdleZshk4aCSPnNn7cQtedPpiwxJvKVGLy714haMzrZg3i41oqWSAGb5bsclFykPtESTTP6ELsDE5-hnQOVVDWnBmShOsOW7UnLUCBRUrWQd_TqUBa8JV7nb1VwFElZaAYZ-y0g3DXSEd4ES_FeVxWlfiuDMvw2Htw6IzBAqgJZ9fzwAKg7qaH0frW-99qcIQLfHnfaTa0867aRu1D7ptGdPGh5l22q7_XdoiiLokgOgJBN1wRQPSKkxYIhCOKGtTHOZFtzwKxfD2y8MDJ4wjsuehjiefsGVsQs9ZGWjOtg-D_q_Pg_s9v97Woo8fcl81pByobjkGeSC6KjLIs90QAJbrh45F3DMM5lvKcrSm0LI8x0E1pK2bDF29d6RdE8S72Q3thIOVqMuANnAAeJzIKdRznMnHaBRB5NTu9HiZSBrREZxHyh6t3DTGfsyShZrA-NEh2QW5anLi84uc_KYHF3l0Ns7WSrs5vdJpxmAUrcAI4zp1Fn7RIcoXUjwpSN2kqFlAf9-Hnz2on54ZApzZowN0vJYoX0YpToArw-cK9LTA89kKXQOnTZFRW6Zs_RA_tp6XD1sQ8OCxxCKXogdggpBPCFd0xDEyUSxyKAnjMZGj_AWEqT4RJ_ROMHFFtQS68R1YRsyxIMDxBN9IrbghAnGiZINccLmWkmU4xVOew0xNokNZeQIrhsphxMn-kmm04Xe-TbIQ_g4hBV8RPXTyK4hv-1AKQdlcV-fwQ8AKlVvtqVy-kBy8tEFcqc1Bmz268ltKwb4uFYyCDlcQYbZC6y0XcB5spOFvdeJzWtZzgiUcRKaIqzX_J9S1Lqs3avEUKjcIUgHz9bUoDR6hsbuSmj3h_ZXf-FP2-LreHeMD9VpGTqVt4zcvbqxv5XyraNie0bFtl1Lh_JLYy5guED5TpaiR_tvozRyPI46fIouUNiH8CmMLvKVUbnpdxMnTp0Z3Sf9PKdP92_PwN3nBRIpaXp1718hMepI2PlXn8YLEERw9IJcSlMt_H3UiSenDv2fl0TwIgyR5w3p0jgAz8HoQgal8XWbqBq7GVpzZXJVLAvVXj5L1iPUqhhauQ6NCIVmn0LLEoMkLcUn_pQrtF5TzFlvrXckN8czmHzoJae6NnoNilUUKhlnacKioCip_CzZkS-hlPk-F1h20MUsrMwMLyeoE0pQVQjZBuukoZ5nk5bFb0tb0bSSq9QRkS4RZ5IdqdT535MpZHzvFc0QXFfOsISiF1dwsVcHQpc2FVC5N_LQmaTWcI-KbbbWRkioXGMLYoRyAPC8ySSZ9-AOMZ2V2K4hiMazue678j86JTcqpV7DwmbZbb2ayg1FKQPHOS3ZWBSSNSdn7YXsXjQWhRCFMNIUevEUpiRMbviTkk3GA1d6N0u5hrkfe32h4NBumQvKOgETciUex_MQo7t-3GSGfDaL_sXIno3Faf-MIOoYHuoKa4u5AJQm2EvOBcVDvEKRiSMqXeTbTcEFpTiLtqCBwZeWQrjCgHhOrRiAKWqYUIPm9ZuvJt8vkunijZdkmshyz0WeNkVzhAfRpA8Fh49lTiWQiqu8LCj51JVJlBpdlSQVIUS9DKu7XaNovAhhpOmZYYJVVwcuddTr0T6bOmb39luHkncuNOm0ncdMGtusO5GM3L6cuyfNal3fs4tokLVYlaNOS1mDrNU-Ztjvo0i4wZTEbJbrwEFNfN7xjCPaRZ2iV5bjxsTdMfGvGCNZFhEP7HlHE6FySiSpiTyouAsVt1CxhTrLprubhWt47m0yTu_lvb0BcQjP8dmA19KhX7rmnCSolCDLUhn9YvCPsyMjpg697Ec1W945tMmiELI4bFUv0Qv9krSoC7KiXpQUBqsLR1WWQ9uLvZYdpPBB5rZI0UZmuEWKcqnEwMU9uLiFiz24FzWXXdYeH2TbBYk9BXthp1ImuNuhtHOqdnl3zs_UzrZo_k_cogtHer1tugDx_3SrjCcoyh2GUnQmn9Ghdn3gRbG0p_Q7DDpqzo4Fr-vipH0CHSDvSP1EZs7S07IomLR7qvFt8DSf8AVSh4BSh4BovPIt-t1jFQLlOPF0auMkwSmxoCF4sDGeUsBcmgsH8XhhnFzB5OYZVnCAESzGxLdtmZ0IynWPzEjCwajigOefN2M8kdHQV1R6H-oSBLZhWDWlMIYgamWKcJ1g_cEF6zSmk4M749dgiPaARQ8CaoPyZ-wwa7oGPB7WxLQQcktMwPRVAwSGNSPdOmxBd49YI22Pfx3eaDwNwf-Ca2JCCM-d2pSRRQ-Fxz8cNjLDus2IxuJxZYXnEOQ2hN1jm0d4DDQpga6YY9XMCAVq73hGnn5tj-583psau50Et3yOgYbhyTXE40SPDn2YGRJphM_8O4Ohka_B2GYrkTFSTTAEstbZCYB4Jl8tAks0OueYOCBzsd9Uqn4p33vuVCFUJ_vrCBTJjcV__5HO97oi43fG676QeJ2J18mA7OUVTOYRSqvykJIN2WIWQDdz_ggRfIOaC1eI8wrSstY9V8CGeAB5JhJSGjA2DIE-6lzQx3MrJKmp1OhTTc0uYmtqik-p0YXYFMi8A1MDHqJIUcaANVzz87Be94uH2VPwMYTcVg8FYg1y-AMIZUA3WGR_ebfO6kbq9XzdThjquXXNov95nrdfHmZzd9P7UvXI1L16lRlDKNyn2hQjlqidI3IIDRZT93sZC6kNDhXPXdrom_C8VknAXXuhaEBb4JUN2gLDy7UB1cjsZN2Z4lKytFSK6etavKbq-K5gCq-f_X0VWX_VQqLPCqwn0ovX9-OMY5aGr7rziq4bEKdwyg1qhR7gqUo0XsxQLRDskRUFXbPSyHiKd7hWMBtHWgdM5vbdYj6dJm-0PF08pfuCh6XbeaGjJGzpeynrMmPQuxBVXrKdnopcZFwG6FgNzdeARtNz07gyF2fo3fhQHnkGGZMPiJt4X5d5AUc66qSrBKXcMzz3speJFH9SjeSAR19Fe9ql75Aou10G2waxuc0i1N5uUehA-TD2bChoWblFxonrwWt8Xs90PO3sxfT9ZJbMzF404gulCjfXS_xzU45aWMtJbNAG6GXcemg0nnkTvFBHOZv7nT-RdmSdA0pzlhWH-vA8OTvr8oLKyzg-W-K7IdK7tU8VE3uKitDboMFI2vGSZS1yKjURSDSe4HlTEDzAH2BCUbJ_Fv28SYsy85l7DcnYXfcLEOtby1-KpPyGy7kqghinJfbotuib_BZ96zkvnRGa3WJif_moMB4nFOi8o8LGrM_kDpsnYzy4sctGc3Nzlikb05eLpmzwxkB-3KKqudoopWG66BRIrhopaqyd6puNbYHxyKgkxYoH2rwGK1T6iuGwvfKGuDaVChojjWRzqPGgL71RkqRjNYhsnNQCU6Tu7lXAAkO-0awDQbuNe6fRutsVNwgLc_zbgZ0vzmAhIdi4B9sBarTf6FSUsUBH1dMzHmq-kMkSZcYpnqsp_cFaDIIyLnNWUFXCXXSyeDY4c3DOMFSJzDgUcwX3CpJxTJWczLgf1xGPp-RDKrr29wp3CYjuzf0qBhM4XaP7VTwmcLpV9zqbO0b0vBT5XqSHEosFxDFVpg-UV365wNhdL1qWjo2LtY3TbL0i2i-4PCvHeF_ngij3ipYW1Szxq720jB9Ia4zu1Xx_5HTR0UkQItQxy6tlDu21M02EV-y4dRP93GxVwaF-LAssDO9l-WiEsfaU2E3X2l-8Ezj3K51UVI7RrD7QquLEVQ4rlMTXdNwrHlIZw7BG1w-pkGHiokZbq9ninPeVag2eM4nRIgT9NxrfLDomsVsp7NQydM39eybV4TRSTHS00KnmTpZHbQU1u_CIpa1u-6GJJ7E37-cLT2IR46aueOrfmsF7p6iEaM-9KzB4pXYaQjzF5nd-83QRQjJHo3rjN88WIcBiFkJiU8rbdhMlzthO728khi3Sv2OlPav0r1fpncKSh8TbVaEJkOi0oC3BV-xXbnyFKeYXnaOnoNPxzNFSHTtXjoKK3UdruIZqe481ZBIYPLsZz3zsHfjYwMdn8G72Dnxi4BMLP7OZUu-oR1eHWQjVMYRqG0IynuCfG08fowuFtD8L7k5Nrt3p3Yi8K4mVdS7ds0qmFEsPPKOLz61wtieQDdoROrAKsGNTqRAY1lYwucT6GYaNdyFUuUoPG5w3BFkWBT6-IINCceXlo0rvwMv4IH1RVo_SYQYFZXjlvzxWjWrXyEVmkrdcwGMpCzxPLGWWC4YFw7qEXKG7lKqG-h8Nk5zKhi6M92rD-DYCb6uMaOueibkN5nR675-19SN3Z1jQuirToOWnwSt4hjG2gwSlOZ13kEQg-9Zmhf8mWcp3TQFNRVtnzYY7CzswBSlmj3V7t91cyMQVuT2nxy84kq5eWR9MEnNObkBkWbcSdqBa2l-Dcguh7ncJhdJtOaXneftOqHsSYsSFBKFzIGIPc39AgTTnx_71cCPM_sGhkUlkxIc__-VPf3n_0wcIRq2cAqPnDqDP4_9KD05a55AMBxdi6WfnEWzH6LLgR57rOIsbvHdSdHw6W798SqxP_dsRjjlfVClbjEDNKbjioB7Lkb59VukHeu0ziLrmx21xgqAUHMsagqf0go-JfFcWmb7mOfTzXp5tLKEmRHLG1stux-TSD-ZhGfb4T9Te0hM1FBIy7nAGQHGTToO7GW-_UHJrqjl-Pq7bvhD7toENvQC7e_-373-CeAl39MYlZaKsTqDwrCiTjJSqbJS-F0GPiNwlCRIl48f1CzI4O_DtvA3snvvuJEux6OhD_BFi-IZOj4L-SKpvjl28xLDiGy_MZbtAF0_9MW02jyEv2XwvWtMPetQhlxmUO20e_cCRlsEglXldkRQRQ-q8OJQNV4rbQGBDOYmO66YUsNP1TFybpdQYDd_L06iLrr4l-ScyP4-8KOgqukQy7dPHuoQDE3t6yYQ6UdNWcdgbe1qccM869RujwoR0BcEUk1tK7LH4mgzRRRuZdeEL2jeEjXWpwCzrAuQd_V1BMENLOLdRKdvWAW0yFU2GNIf35tJD0676Z3rB1koZmRpc764scrbntO7a3d3BRyS3UOsAnRWKS6Gfx6BZsqFPa_5W4L-SRFI9cmlxbvHGrOl1aSbBagXREL6BmB78UDkDg6CJ5YwdbJy5ZopLIoMYn4uN7I0KM2JgLaAXdTjL-PvDD4fizVfx-1mSfPsmNHekgjv44wpmiTsq6OdVnlVIlvCf-ozRswoyr0lLzPsI_Sj3joxsbEqLFTdXbOoKS4sv2IbO89-LtqED4dmG_siebcDYkB5ewIEVO2CABbpS6mzEe7mMcqXPUI0W0Q01Upk9a5-AnFmcAF-t9KxN1xD5BL5uiPT8poJ40RSRK6TnfZ_yOt9iJkpvic3TA9yT-oI5mk_b6t3_1hzldMdwUx9KKpjgFq7Otq_VHWtkOsO-gWQOS2N5ukr3qvXpIZkREl29nFs1es0m9cZPafwc5576w79kmO6a-gApq1NG74CcgSLDe4sv_I9lrWAneX0APZkosxrwISHKW_6gBUtyc6IA1aFU5SUb1aMYnw4n07BjukYQT1Hog26jNb-_3pTRu8Xfbsp6JEbjBbE1xldtI_u4TfPWMdFFb3C-Rqz1v5tOFm9gCW--SpL5fDJ7c_vPto1ePPkvPkEhBJ1v-Ppr0FZzdmY1TTp6Fh_e9p_Yf_-nD_T9Pw
