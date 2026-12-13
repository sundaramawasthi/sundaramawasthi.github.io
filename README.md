# Sundram Awasthi: portfolio

Live at https://sundramportfolios.netlify.app and https://sundaramawasthi.github.io

A Flutter web app with Firebase (free Spark plan) as the backend.

## Editing the site

You do not need to change code to update the portfolio.

1. Open the site and click **Admin login** at the bottom of the page.
2. Sign in with Google as the admin account.
3. Use the pencil and bin buttons on any card, the **Add** buttons on each section, and **Edit profile** at the top.
4. To attach documents, click the pencil (or the folder button) on a subject or card. You can create folders and subfolders, upload PDFs and images, and add links.

Changes are saved in Firestore and appear on both addresses straight away.

## How it is built

- lib/data.dart: built-in content. Edits made on the site override it.
- lib/main.dart: page layout and sections.
- lib/ui.dart: cards, grid and animations.
- lib/admin.dart: edit windows for cards, profile, headings and subjects.
- lib/docs.dart: folder and file manager. Files are stored in pieces in Firestore, so no paid Storage plan is needed.
- lib/store.dart: reads Firestore and merges it with the built-in content.
- firebase/firestore.rules: database rules. Everyone can read; only the admin can write; anyone can send a contact message.

Every push to main is built and deployed by GitHub Actions (GitHub Pages) and by Netlify (netlify.toml).
