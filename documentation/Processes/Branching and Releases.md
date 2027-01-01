### How work gets from a Jira ticket to a released build

Tickets are collected on a shared branch, usually one per epic. When the shared branch is ready, the version number is updated and the branch is merged into `main`, which releases a new build.

```
bugfix/SSG-12  ──┐
bugfix/SSG-27  ──┼──>  epic/SSG-1-bug-fixes-2  ──>  main  ──>  itch.io + Discord
bugfix/SSG-10  ──┘      (version updated here)
```

## Branch names

| **Branch** | **Use for**                                         | **Created from** | **Merged into** | **Example**                    |
| ---------- | --------------------------------------------------- | ---------------- | --------------- | ------------------------------ |
| `epic/`    | Shared branch that collects tickets for a release   | `main`           | `main`          | `epic/SSG-14-orders-deliveries` |
| `feature/` | Stories and new features                            | Shared branch    | Shared branch   | `feature/SSG-13`               |
| `bugfix/`  | Bugs                                                | Shared branch    | Shared branch   | `bugfix/SSG-12`                |
| `task/`    | Everything else, e.g. docs, pipeline, engine updates | Shared branch    | Shared branch   | `task/SSG-9`                   |

- Name ticket branches after the ticket only, e.g. `bugfix/SSG-12`
- Name shared branches after the epic, with a short description, e.g. `epic/SSG-14-orders-deliveries`
- An epic that has more than one release gets a new shared branch each time, with a number on the end, e.g. `epic/SSG-1-bug-fixes-2`
- Small jobs that don't affect the game, e.g. a README update, can use a `task/` branch that goes straight into `main`. If there is no ticket, use a short description instead, e.g. `task/update-readme`. Leave the version number alone and nothing will be released

## Working on a ticket

- Step 1 - If the shared branch doesn't exist yet, create it from the latest `main`
- Step 2 - Create a branch for the ticket from the shared branch. Use one branch per ticket
- Step 3 - Make the changes and test them locally
- Step 4 - Open a PR into the **shared branch**
	- Note: GitHub selects `main` as the base branch by default, so change it when opening the PR
- Step 5 - Fill in the PR template (see Filling in the PR template)
- Step 6 - Merge the PR and delete the ticket branch

## Releasing a build

- Step 1 - Check that every ticket planned for the release has been merged into the shared branch
- Step 2 - Merge the latest `main` into the shared branch, and fix any conflicts
- Step 3 - Test the game on the shared branch, with all the changes together
- Step 4 - Update the version number on the shared branch. In Godot, go to **Project** -> **Project Settings** -> **Application** -> **Config** -> **Version**
	- Note: the version number is what triggers a release. If it hasn't changed, nothing is deployed or announced
- Step 5 - Open a PR from the shared branch into `main`
- Step 6 - Fill in the PR template, including the `Build Notes`. Check these before merging, as later edits won't be picked up
- Step 7 - Merge the PR. The pipeline then:
	- Checks that the version number has changed
	- Builds the Windows version and uploads it to itch.io
	- Announces the release on Discord, with the version number, build notes and download link
- Step 8 - Check that the run passed in the **Actions** tab on GitHub, and that the announcement looks right on Discord
- Step 9 - Delete the shared branch. If any other shared branches are open, merge the latest `main` into them

## Filling in the PR template

Every PR starts with the same template, but how it is filled in depends on the type of PR.

| **Section**          | **Ticket PR**                               | **Release PR**                                    |
| -------------------- | ------------------------------------------- | ------------------------------------------------- |
| Description          | What changed and why, with the ticket number | Summary of the release, with the tickets included |
| Build Notes          | Changes and fixes in this PR                | Everything in the release, shown on Discord       |
| Gameplay             | What changes for the player                 | What changes for the player                       |
| Testing              | Tick what was tested                        | Tick what was tested on the shared branch         |
| Screenshots / Videos | Add for any visual changes                  | Optional                                          |

Start the PR title with the ticket number, e.g. `SSG-27: Fix total earnings`. For a release PR, use the version number, e.g. `Release 0.1.5: Bug fixes`.

## Writing the Build Notes

Fill in the `Build Notes` on every PR:

- **Ticket PRs** - summarise what the PR changes. These aren't announced, but keep a history of each change for developers, and can be used to put together the release notes
- **Release PRs** - list everything in the release. These are shown to playtesters in the Discord announcement, so write them for players rather than developers

For example, in a release PR:

```
## Build Notes

✨ Changes

- Added a 30 mph speed limiter to the van

🐛 Bug Fixes

- Total Earnings on the stats screen now shows everything you have earned
```

- List each item under `Changes` or `Bug Fixes`. Leave `None` under a heading that has nothing to list
- Keep the `## Build Notes` heading exactly as it is in the template, or the notes won't be found
- Don't add another `##` heading inside the notes, as everything after it is left out
- Keep release notes under 1,000 characters, as anything longer is cut off on Discord

If no build notes are found on a release PR, the build still goes to itch.io, but the Discord announcement waits for approval. To approve or reject it, open the run in the **Actions** tab and select **Review deployments**. Approving it posts "No build notes provided."

Note: a template left as `None` under both headings still counts as having build notes, so it is announced without asking for approval.
