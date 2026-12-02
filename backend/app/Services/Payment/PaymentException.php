<?php

namespace App\Services\Payment;

use RuntimeException;

class PaymentException extends RuntimeException
{
    public function __construct(
        string $message,
        public readonly int $statusCode = 422,
        public readonly string $errorCode = 'PAYMENT_ERROR',
    ) {
        parent::__construct($message);
    }
}
