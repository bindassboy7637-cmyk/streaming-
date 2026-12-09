# Streaming starter (Supabase + Cloudflare R2 or any S3 bucket)

Accounts, titles, episodes, watchlist: Supabase. Video files: a private R2 or S3 bucket.
The browser uploads straight to the bucket with a short-lived signed link, so your server never carries the video.
NOT TESTED end to end. Check current Supabase and Cloudflare/AWS docs and pricing before relying on it.

## 1. Supabase
1. Create a project at supabase.com.
2. SQL Editor: paste and run `supabase/schema.sql`.
3. Authentication > Providers > Email: turn OFF "Confirm email" (a User ID is mapped to a placeholder email).
4. Settings > API: copy the Project URL and the `anon` public key.

## 2. Bucket (Cloudflare R2 shown)
1. Cloudflare dashboard > R2 > Create bucket (keep it PRIVATE).
2. R2 > Manage API tokens > create a token with Object Read & Write for that bucket. Copy the Access Key ID and Secret.
3. Bucket > Settings > CORS policy, so the browser may upload and play:
```
[{"AllowedOrigins":["https://YOUR-SITE-DOMAIN"],"AllowedMethods":["GET","PUT","HEAD"],"AllowedHeaders":["content-type"],"MaxAgeSeconds":3600}]
```
4. Your endpoint is `https://ACCOUNT_ID.r2.cloudflarestorage.com` (shown in the R2 dashboard).
For AWS S3 use `https://s3.REGION.amazonaws.com` and set `S3_REGION` to your region.

## 3. Deploy the function
```
npm i -g supabase
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase secrets set S3_ENDPOINT=https://ACCOUNT_ID.r2.cloudflarestorage.com S3_BUCKET=your-bucket S3_ACCESS_KEY_ID=xxxx S3_SECRET_ACCESS_KEY=xxxx
supabase functions deploy video
```

## 4. Frontend
1. Open `index.html`, fill in `CFG` (Supabase url and anon key).
2. Host the file (Netlify, Vercel, Cloudflare Pages, GitHub Pages) on the domain you put in CORS.
3. Open it, create your account, then in the SQL Editor run:
   `update profiles set is_admin=true where username='YOUR_USERNAME';`
4. Reload. Add title, add episode, Upload video, Delete episode and Delete title now show for you only. Deleting a title also deletes all its episodes and their video files from the bucket.

## Upload limit
- The limit is 5 GB per video (`MAX_BYTES` in `index.html`). A single upload to R2/S3 cannot go above about 5 GB, so do not raise it without adding multipart upload.
- The check runs in the browser. The bucket's own limit is the real hard stop.
- Allowed types: MP4 and WebM.

## Notes
- The video is a plain MP4/WebM file, played by the browser. There is no HLS and no quality switching. For that, use a service like Cloudflare Stream or Mux.
- Playback links expire after 1 hour. Only signed-in users can get one, and only for videos attached to an episode.
- Never put the bucket keys or the Supabase service_role key in index.html.
- Only upload videos you own or have rights to. Storage and operations are billed by usage.

## Install it as an app on a phone (PWA)
The folder now has `manifest.json`, `sw.js` and two icons, so the site is installable.
1. Upload ALL of these files together, in the same folder, to your host: `index.html`, `manifest.json`, `sw.js`, `icon-192.png`, `icon-512.png`.
2. The address must be https:// (Netlify, Vercel, Cloudflare Pages and GitHub Pages all give you that).
3. Open the link in Chrome (Android) or Safari (iPhone), then choose "Add to Home Screen" (Android may also show "Install app").
4. It opens full screen with its own icon and name. It still needs internet for login and videos.
Replace the two PNG icons with your own artwork (same file names, 192x192 and 512x512) if you want a different icon.

## A real Android app file (APK) with Capacitor, optional
```
npm init -y
npm i @capacitor/core @capacitor/cli @capacitor/android
npx cap init Streaming com.yourname.streaming --web-dir=www
mkdir www && cp index.html manifest.json sw.js icon-*.png www/
npx cap add android
npx cap sync
npx cap open android      # builds the APK in Android Studio
```
Play Store needs a developer account. iPhone builds need a Mac and an Apple developer account. Check the current store rules and fees. Add your host address to the bucket CORS list and Supabase allowed URLs if the app calls them from a different address.
