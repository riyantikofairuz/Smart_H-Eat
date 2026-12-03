<?php

use App\Http\Controllers\Api\CatalogController;
use App\Http\Controllers\Api\DeviceCommandController;
use App\Http\Controllers\Api\MidtransWebhookController;
use App\Http\Controllers\Api\Operator\OperatorAuthController;
use App\Http\Controllers\Api\Operator\OperatorCatalogController;
use App\Http\Controllers\Api\Operator\OperatorReportController;
use App\Http\Controllers\Api\OrderPaymentController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');

Route::get('/menus', [OperatorCatalogController::class, 'menus']);
Route::get('/categories', [OperatorCatalogController::class, 'categories']);
Route::post('/operator/login', [OperatorAuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/operator/logout', [OperatorAuthController::class, 'logout']);
    Route::post('/menus', [OperatorCatalogController::class, 'storeMenu']);
    Route::put('/menus/{id}', [OperatorCatalogController::class, 'updateMenu']);
    Route::delete('/menus/{id}', [OperatorCatalogController::class, 'destroyMenu']);
    Route::put('/categories/sync', [OperatorCatalogController::class, 'syncCategories']);
});

Route::prefix('v1')->group(function () {
    Route::get('/promotions', [CatalogController::class, 'promotions']);
    Route::get('/catalog', [CatalogController::class, 'catalog']);

    Route::post('/orders/checkout', [OrderPaymentController::class, 'checkout']);
    Route::get('/orders/{orderCode}/status', [OrderPaymentController::class, 'status']);
    Route::post('/orders/{orderCode}/cancel', [OrderPaymentController::class, 'cancel']);

    Route::post('/webhooks/midtrans', [MidtransWebhookController::class, 'handle']);

    Route::get('/device/commands/pending', [DeviceCommandController::class, 'pending']);
    Route::post('/device/commands/{id}/ack', [DeviceCommandController::class, 'acknowledge']);

    Route::prefix('operator')->group(function () {
        Route::post('/login', [OperatorAuthController::class, 'login']);

        Route::middleware('auth:sanctum')->group(function () {
            Route::post('/logout', [OperatorAuthController::class, 'logout']);
            Route::get('/me', [OperatorAuthController::class, 'me']);

            Route::get('/categories', [OperatorCatalogController::class, 'categories']);
            Route::put('/categories/sync', [OperatorCatalogController::class, 'syncCategories']);

            Route::get('/menus', [OperatorCatalogController::class, 'menus']);
            Route::post('/menus', [OperatorCatalogController::class, 'storeMenu']);
            Route::put('/menus/{id}', [OperatorCatalogController::class, 'updateMenu']);
            Route::delete('/menus/{id}', [OperatorCatalogController::class, 'destroyMenu']);
            Route::post('/menus/{id}/restock', [OperatorCatalogController::class, 'restockMenu']);

            Route::get('/restock-logs', [OperatorCatalogController::class, 'restockLogs']);
            Route::get('/orders', [OperatorReportController::class, 'orders']);
            Route::get('/reports/sales', [OperatorReportController::class, 'salesReport']);
        });
    });
});
