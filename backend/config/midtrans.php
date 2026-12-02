<?php

return [
    'is_production' => (bool) env('MIDTRANS_IS_PRODUCTION', false),
    'server_key' => (string) env('MIDTRANS_SERVER_KEY', ''),
    'client_key' => (string) env('MIDTRANS_CLIENT_KEY', ''),
    'signature_secret_key' => (string) env('MIDTRANS_SIGNATURE_SECRET_KEY', ''),
    'mock_mode' => (bool) env('MIDTRANS_MOCK_MODE', false),
    'expiry_minutes' => (int) env('ORDER_EXPIRY_MINUTES', 5),
    'sandbox_base_url' => 'https://api.sandbox.midtrans.com',
    'production_base_url' => 'https://api.midtrans.com',
    'timeout_seconds' => (int) env('MIDTRANS_TIMEOUT_SECONDS', 15),
];
