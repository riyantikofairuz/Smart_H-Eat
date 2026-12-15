<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Menu extends Model
{
    use HasFactory;

    protected $fillable = [
        'category_id',
        'name',
        'description',
        'price',
        'image_url',
        'stock',
        'max_slot',
        'min_stock_threshold',
        'is_active',
    ];

    protected $casts = [
        'price' => 'integer',
        'stock' => 'integer',
        'max_slot' => 'integer',
        'min_stock_threshold' => 'integer',
        'is_active' => 'boolean',
    ];

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function restockLogs()
    {
        return $this->hasMany(RestockLog::class);
    }

    public function salesSummaries()
    {
        return $this->hasMany(SalesSummary::class);
    }

    public function orders()
    {
        return $this->hasMany(Order::class);
    }
}
