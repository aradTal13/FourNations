# Firebase setup: online leaderboard and web build

What you need to do once, with your own Google account. Everything stays on the free
**Spark** plan. You never type a password into the terminal or into the game, and no
private keys or service-account files are needed.

## 1. Create the project (Firebase console)
1. Open https://console.firebase.google.com and sign in with your Google account.
2. Click **Create a project** (or **Add project**).
3. Project name: something neutral, with **no Avatar words** (for example `fn-proto-7k3`).
   The project id becomes part of the web address, so check the id shown under the name
   field too. Click **Continue**.
4. Turn **off** "Enable Google Analytics for this project". Click **Create project**, wait,
   then click **Continue**.
5. Stay on the **Spark** (free) plan. Don't click **Upgrade**, and never add a billing account.

## 2. Create the Firestore database
1. In the left menu, click **Build**, then **Firestore Database**.
2. Click **Create database**.
3. Edition (if asked): pick **Standard**. Location: one near you (for example `eur3 (europe-west)`).
   You can't change it later. Click **Next**.
4. Pick **Start in production mode** (everything stays locked until our rules are deployed).
   Click **Create**.

## 3. Get the project id and web API key
1. Click the **gear icon** next to "Project Overview" (top left), then **Project settings**.
2. On the **General** tab, scroll to **Your apps** and click the **</>** (Web) icon.
3. App nickname: `game`. Leave **"Also set up Firebase Hosting"** unticked.
   Click **Register app**.
4. The page shows a `firebaseConfig` block. Copy two values from it:
   `projectId` and `apiKey`. Click **Continue to console**.
5. Paste them into `data/online.gd` (`PROJECT_ID` and `API_KEY`), or send them to Claude.
   The web API key is **not a password**: it's a public identifier that ships inside every
   build of the game. What protects the data is `firestore.rules`.

Optional, recommended: limit what the key can do.
1. Open https://console.cloud.google.com/apis/credentials and pick your project at the top.
2. Under **API Keys**, click **Browser key (auto created by Firebase)**.
3. Under **API restrictions**, pick **Restrict key**. Tick **Cloud Firestore API**, then click **OK**.
4. Leave **Application restrictions** at **None**. Website restrictions would block the
   Windows and Mac builds. Click **Save**.

## 4. Install the Firebase CLI and log in
Node.js is already installed on this PC.
1. Open PowerShell and run:
   `npm install -g firebase-tools`
2. Then run:
   `firebase login`
   - If it asks whether Firebase may collect usage info, answer `n`.
   - A browser tab opens. Choose your Google account and click **Allow**.
   - Close the tab when it says "Firebase CLI Login Successful".
3. Check it with `firebase projects:list`. Your project should be listed.

You don't need to run `firebase init`, because `firebase.json` is already in the repo.

## 5. Build and deploy
From the project folder:
1. `powershell -ExecutionPolicy Bypass -File tools\export_all.ps1`
   (builds Windows, Mac and Web)
2. `powershell -ExecutionPolicy Bypass -File tools\deploy_web.ps1`
   - This deploys the security rules and the leaderboard index to Firestore.
   - It also puts the web build on a **preview link** that expires after 30 days.
   - The link is printed at the end, for example `https://fn-proto-7k3--playtest-ab12cd34.web.app`.
   - The first time, the index takes a few minutes to build. Until then the leaderboard shows "Leaderboard offline".
3. Run the deploy again any time to update the build or renew the link. The link stays the same.

## Keeping it low-visibility
While the game uses Avatar names, the page must not be public.

**What's already in place:**
- The default deploy is a preview channel. Its address has a random part and expires.
  Your main `<project>.web.app` site keeps showing Firebase's empty placeholder page.
- The page asks search engines not to list it, three ways:
  - a `noindex` meta tag in the HTML
  - an `X-Robots-Tag: noindex` header on every file
  - a `robots.txt` that blocks everything
- The project id is neutral.

**What would make it public. Don't do any of these:**
- Posting the link anywhere public: social media, Discord servers, Reddit, forums, YouTube
  descriptions, or a public GitHub README. Send it only directly to testers.
- Deploying with `-Live` and then sharing `<project>.web.app`. Note that
  `<project>.firebaseapp.com` serves the same site.
- Connecting a custom domain.
- Submitting the site to Google Search Console or any other "add your site" service.
- Making an itch.io page Public, or embedding the build on any public page.
- Giving the project, app or link any Avatar names.

**Good to know:**
- Firebase Hosting has no password option. Anyone who has the link can play.
- Anyone who knows the project id can read the leaderboard (that's by design).

## Removing bad leaderboard entries
The game can't edit or delete entries; the rules forbid it. You can still remove them in
the console:
1. Open **Firestore Database > Data**.
2. Open `scores` and click the entry.
3. Click the **⋮** menu and choose **Delete document**.
