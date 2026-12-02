<?php

namespace App\Services\Payment;

use Illuminate\Support\Facades\Http;
use Throwable;

class MidtransQrisService
{
    public function baseUrl(): string
    {
        return config('midtrans.is_production')
            ? (string) config('midtrans.production_base_url')
            : (string) config('midtrans.sandbox_base_url');
    }

    public function serverKey(): string
    {
        return trim((string) config('midtrans.server_key'));
    }

    public function signatureSecretKey(): string
    {
        $secret = trim((string) config('midtrans.signature_secret_key'));

        return $secret !== '' ? $secret : $this->serverKey();
    }

    public function isMockMode(): bool
    {
        return (bool) config('midtrans.mock_mode');
    }

    public function createQrisCharge(
        string $gatewayOrderId,
        int $grossAmount,
        array $itemDetails,
        int $expiryMinutes = 5,
    ): array {
        if ($this->isMockMode()) {
            return [
                'gateway_order_id' => $gatewayOrderId,
                'transaction_status' => 'pending',
                'qr_string' => '00020101021226670016COM.MIDTRANS.MOCK01189360050300000879140214' . $gatewayOrderId . '530336054' . strlen((string) $grossAmount) . $grossAmount . '5802ID5911SMART H-EAT6005BATAM6304MOCK',
                'qr_url' => 'https://simulator.sandbox.midtrans.com/v2/qris/mock/' . urlencode($gatewayOrderId),
                'raw' => [
                    'status_code' => '201',
                    'status_message' => 'Mock QRIS transaction is created',
                    'order_id' => $gatewayOrderId,
                    'gross_amount' => (string) $grossAmount,
                    'payment_type' => 'qris',
                    'transaction_status' => 'pending',
                ],
            ];
        }

        $serverKey = $this->serverKey();
        if ($serverKey === '') {
            throw new PaymentException(
                'MIDTRANS_SERVER_KEY belum dikonfigurasi pada server.',
                500,
                'MIDTRANS_CONFIG_MISSING'
            );
        }

        $payload = [
            'payment_type' => 'qris',
            'transaction_details' => [
                'order_id' => $gatewayOrderId,
                'gross_amount' => $grossAmount,
            ],
            'item_details' => $itemDetails,
            'qris' => [
                'acquirer' => 'gopay',
            ],
            'custom_expiry' => [
                'expiry_duration' => $expiryMinutes,
                'unit' => 'minute',
            ],
        ];

        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->asJson()
                ->timeout((int) config('midtrans.timeout_seconds', 15))
                ->post($this->baseUrl() . '/v2/charge', $payload);
        } catch (Throwable $e) {
            throw new PaymentException(
                'Gagal menghubungi payment gateway Midtrans: ' . $e->getMessage(),
                502,
                'MIDTRANS_CONNECTION_FAILED'
            );
        }

        $body = $response->json() ?? [];
        $statusCode = (string) ($body['status_code'] ?? $response->status());

        if (! $response->successful() || ! in_array($statusCode, ['200', '201'], true)) {
            $message = (string) ($body['status_message'] ?? 'Gagal membuat kode QRIS di Midtrans.');
            throw new PaymentException($message, 502, 'MIDTRANS_CHARGE_REJECTED');
        }

        $qrUrl = null;
        foreach (($body['actions'] ?? []) as $action) {
            $actionName = (string) ($action['name'] ?? '');
            if ($actionName === 'generate-qr-code') {
                $qrUrl = $action['url'] ?? null;
                break;
            }
            if ($actionName === 'generate-qr-code-v2' && $qrUrl === null) {
                $qrUrl = $action['url'] ?? null;
            }
        }

        return [
            'gateway_order_id' => (string) ($body['order_id'] ?? $gatewayOrderId),
            'transaction_status' => (string) ($body['transaction_status'] ?? 'pending'),
            'qr_string' => $body['qr_string'] ?? null,
            'qr_url' => $qrUrl,
            'raw' => $body,
        ];
    }

    public function fetchTransactionStatus(string $gatewayOrderId): array
    {
        if ($this->isMockMode()) {
            return [
                'order_id' => $gatewayOrderId,
                'transaction_status' => 'pending',
                'fraud_status' => 'accept',
                'status_code' => '201',
            ];
        }

        $serverKey = $this->serverKey();
        if ($serverKey === '') {
            throw new PaymentException(
                'MIDTRANS_SERVER_KEY belum dikonfigurasi pada server.',
                500,
                'MIDTRANS_CONFIG_MISSING'
            );
        }

        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout((int) config('midtrans.timeout_seconds', 15))
                ->get($this->baseUrl() . '/v2/' . urlencode($gatewayOrderId) . '/status');
        } catch (Throwable $e) {
            throw new PaymentException(
                'Gagal mengecek status transaksi ke Midtrans: ' . $e->getMessage(),
                502,
                'MIDTRANS_STATUS_FAILED'
            );
        }

        return $response->json() ?? [];
    }

    public function cancelTransaction(string $gatewayOrderId): array
    {
        if ($this->isMockMode()) {
            return [
                'order_id' => $gatewayOrderId,
                'transaction_status' => 'cancel',
                'status_code' => '200',
            ];
        }

        $serverKey = $this->serverKey();
        if ($serverKey === '') {
            return [];
        }

        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout((int) config('midtrans.timeout_seconds', 15))
                ->post($this->baseUrl() . '/v2/' . urlencode($gatewayOrderId) . '/cancel');

            return $response->json() ?? [];
        } catch (Throwable) {
            return [];
        }
    }

    public function verifySignature(
        string $orderId,
        string $statusCode,
        string $grossAmount,
        string $signatureKey,
    ): bool {
        $secretKey = $this->signatureSecretKey();
        if ($secretKey === '' || $signatureKey === '') {
            return false;
        }

        $expected = hash('sha512', $orderId . $statusCode . $grossAmount . $secretKey);

        return hash_equals($expected, strtolower($signatureKey));
    }
}
