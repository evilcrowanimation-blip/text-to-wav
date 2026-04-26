Wav  Text  Laravel scaffold (quick)

Eta chhoto guide jevabe Laragon + Laravel use kore Google Cloud Speech-to-Text (STT) diye WAV/MP3 theke text ber korte paren.

Prerequisites
- Laragon (Windows) running PHP 8.1+ (apnar screenshot-e Laragon ache).
- Composer installed (Laragon er terminal theke use korte paren).
- ffmpeg (optional, audio convert korte).
- Google Cloud project with Speech-to-Text API enabled.
- Service-account JSON key (download kore project e rakhben).
- (Optional) Google Cloud Storage bucket for large files.

Quick scaffold
1) Create a new Laravel project (Laragon terminal or command prompt):

```bash
cd C:\\laragon\\www
composer create-project laravel/laravel wav-to-text
cd wav-to-text
```

2) Install Google Cloud PHP libs:

```bash
composer require google/cloud-speech google/cloud-storage
```

3) Copy the example controller and route into your Laravel app:
- Controller: place scaffold/TranscriptionController.php --> app/Http/Controllers/TranscriptionController.php
- Route: add the snippet from scaffold/routes_api_snippet.txt into routes/api.php
- Frontend: copy scaffold/public_index.html to public/index.html (or a blade view)

4) .env additions (example):

```
GOOGLE_APPLICATION_CREDENTIALS=C:\\laragon\\www\\wav-to-text\\keys\\service-account.json
GOOGLE_CLOUD_STORAGE_BUCKET=your-gcs-bucket-name
GOOGLE_SPEECH_LANGUAGE=bn-BD
```

- Put your service-account JSON in keys/service-account.json (or any path) and set GOOGLE_APPLICATION_CREDENTIALS accordingly.
- If you will process long files (>10 MB), create a GCS bucket and set its name in GOOGLE_CLOUD_STORAGE_BUCKET.

Run & test
- Start Laragon (Apache) so project is served, or run:

```bash
php artisan serve --host=127.0.0.1 --port=8000
```

- Open http://localhost:8000/ and use the simple upload UI.

Notes & tips
- For best accuracy convert to 16kHz mono WAV before upload:

```bash
ffmpeg -i input.mp3 -ac 1 -ar 16000 output.wav
```

- Small files (<=10 MB) are sent inline (synchronous). Large files are uploaded to GCS and processed asynchronously.
- Make sure the service account has roles: "Cloud Speech Client" and (if uploading) "Storage Object Admin".
- On Windows you can also set the environment variable globally:

```powershell
setx GOOGLE_APPLICATION_CREDENTIALS "C:\\path\\to\\service-account.json"
```

If you want, ami porer step e TTS (text-to-speech) add kore dibo. Otherwise try these steps and bolen jodi kono error thake.