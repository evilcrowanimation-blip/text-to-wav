<?php

namespace App\\Http\\Controllers;

use Illuminate\\Http\\Request;
use Google\\Cloud\\Speech\\V1\\SpeechClient;
use Google\\Cloud\\Speech\\V1\\RecognitionConfig;
use Google\\Cloud\\Speech\\V1\\RecognitionAudio;
use Google\\Cloud\\Storage\\StorageClient;

class TranscriptionController extends Controller
{
    public function transcribe(Request $request)
    {
        $request->validate([
            'audio' => 'required|file|mimes:wav,mp3,flac,ogg'
        ]);

        $file = $request->file('audio');
        $stored = $file->store('audio');
        $path = storage_path('app/' . $stored);
        $filesize = filesize($path);
        $languageCode = $request->input('language', env('GOOGLE_SPEECH_LANGUAGE', 'bn-BD'));

        // Ensure GOOGLE_APPLICATION_CREDENTIALS is set (either in .env or as system env)
        if (env('GOOGLE_APPLICATION_CREDENTIALS')) {
            putenv('GOOGLE_APPLICATION_CREDENTIALS=' . env('GOOGLE_APPLICATION_CREDENTIALS'));
        }

        $speech = new SpeechClient(['credentials' => env('GOOGLE_APPLICATION_CREDENTIALS') ?: null]);

        try {
            // Small file: synchronous recognize (fast)
            if ($filesize <= 10 * 1024 * 1024) {
                $content = file_get_contents($path);

                $config = (new RecognitionConfig())
                    ->setLanguageCode($languageCode)
                    ->setEnableAutomaticPunctuation(true);

                $audio = (new RecognitionAudio())->setContent($content);

                $response = $speech->recognize($config, $audio);

                $transcript = '';
                foreach ($response->getResults() as $result) {
                    $transcript .= $result->getAlternatives()[0]->getTranscript();
                }

                $speech->close();

                return response()->json(['transcript' => $transcript]);
            }

            // Large file: upload to GCS then longRunningRecognize
            $bucket = env('GOOGLE_CLOUD_STORAGE_BUCKET');
            if (!$bucket) {
                return response()->json(['error' => 'GOOGLE_CLOUD_STORAGE_BUCKET is not configured'], 500);
            }

            $storage = new StorageClient(['keyFilePath' => env('GOOGLE_APPLICATION_CREDENTIALS')]);
            $bucketObj = $storage->bucket($bucket);
            $objectName = 'audio/' . basename($path);
            $bucketObj->upload(fopen($path, 'r'), ['name' => $objectName]);

            $gcsUri = "gs://{$bucket}/{$objectName}";

            $config = (new RecognitionConfig())
                ->setLanguageCode($languageCode)
                ->setEnableAutomaticPunctuation(true);

            $operationResponse = $speech->longRunningRecognize($config, (new RecognitionAudio())->setUri($gcsUri));
            $operationResponse->pollUntilComplete();

            if (!$operationResponse->operationSucceeded()) {
                $error = $operationResponse->getError();
                return response()->json(['error' => $error->getMessage()], 500);
            }

            $result = $operationResponse->getResult();
            $transcript = '';
            foreach ($result->getResults() as $r) {
                $transcript .= $r->getAlternatives()[0]->getTranscript();
            }

            $speech->close();

            return response()->json(['transcript' => $transcript]);

        } catch (\\Exception $e) {
            $speech->close();
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }
}
