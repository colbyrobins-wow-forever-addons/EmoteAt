# CurseForge upload kit

Current prepared release: **1.2.0**. Follow `../DEVELOPMENT.md` for development,
in-game acceptance, and release preparation. Public upload is a separate step.

## Automated upload

Pushing a `v<version>` tag runs `.github/workflows/ci-release.yml`, which
creates the GitHub Release and uploads the packaged ZIP to CurseForge project
1834297 with `changelog-<version>.md` as its changelog. It needs the
`CF_API_TOKEN` repository secret (set) and `## X-Curse-Project-ID` in the TOC
(set). The project description, logo, and other project fields are updated by
hand. After the first upload, check the file's game version on CurseForge: it
must be **Forever 1.60.1**.

## Project fields

| Field | Value |
| --- | --- |
| Game | World of Warcraft |
| Name | Emote At |
| Project ID | 1834297 |
| Summary | Right-click or Shift + right-click any player or friend to open a ring of emotes, then click one to perform it at them. |
| Project class | Addons |
| Main category | Chat & Communication |
| Additional category | Roleplay |
| Logo | `../assets/logo.png` (400 x 400, original artwork; see `../assets/logo-notes.md`) |
| Description | Paste `curseforge-description.md` using Markdown mode |
| Comments | Enabled for feedback |
| Experimental | Off |
| License | MIT License (matches `LICENSE` in the repository) |
| Source / issue URL | Source: https://github.com/colbyrobins-wow-forever-addons/EmoteAt · Issues: https://github.com/colbyrobins-wow-forever-addons/EmoteAt/issues |
| Dependencies | None |

## File upload fields (manual upload only)

- File: `dist/EmoteAt-1.2.0.zip`, built from the tag:
  `git archive --format=zip --prefix=EmoteAt/ -o dist/EmoteAt-1.2.0.zip v1.2.0:EmoteAt`
- Display name: **Emote At 1.2.0 — Forever**.
- Game version type/flavor: **Forever**.
- Supported game version: **1.60.1** (interface 16001).
- Release type: **Release**.
- Changelog: paste `changelog-1.2.0.md`.
- Dependencies / related projects: none.

If Forever or 1.60.1 is unavailable in the upload form, stop and verify the
project selection or contact CurseForge support. Do not substitute Retail or
Classic Era.

## Submission steps

1. Sign into the CurseForge author dashboard and open the Emote At project.
2. Set the project fields above, upload the logo, and paste the description.
3. Confirm the automated 1.2.0 file is listed as Forever 1.60.1, or upload the
   ZIP manually with the fields above.
4. Submit for moderation and watch notifications for approval or requests.

The ZIP contains one top-level `EmoteAt` folder with its TOC, Lua files,
`Bindings.xml`, README, and CHANGELOG. It excludes tests, scripts, assets, and release files.

## Optional screenshots

Capture real in-game screenshots: the right-click menu with the Emote At
entry, the wheel open over a player with one emote hovered, a few of the
wheel designs, and the settings window with its preview. Never present
a mockup as an in-game screenshot.

## Copy-ready upload assistant prompt

```text
Help me open my existing CurseForge World of Warcraft addon project "Emote At" (project ID 1834297) and prepare it for its 1.2.0 release. Use the metadata and exact copy in release/UPLOAD-GUIDE.md, release/curseforge-description.md, and release/changelog-1.2.0.md. Upload assets/logo.png as the project logo. Set the main category to Chat & Communication and the additional category to Roleplay. Confirm the 1.2.0 file uploaded by GitHub Actions is marked Forever / 1.60.1 with release type Release; if it is missing, upload dist/EmoteAt-1.2.0.zip with those settings. There are no addon dependencies. Use the MIT license. Set the source link to https://github.com/colbyrobins-wow-forever-addons/EmoteAt and the issues link to https://github.com/colbyrobins-wow-forever-addons/EmoteAt/issues. Do not claim compatibility with Retail or Classic Era. Prepare all fields for review and stop before final public submission.
```

## Announcement copy

```text
I made Emote At for WoW Forever: right-click (or Shift + right-click) any player or friend and a gold ring of emotes pops up at your cursor. Click one to wave, hug, cheer, or bow at them. Customize the wheel with /ea. Available on CurseForge: [paste your approved project link]
```

## References

- https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project
- https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips
