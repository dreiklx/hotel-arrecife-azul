<?php

namespace App\Providers;

use App\Models\Hotel;
use Illuminate\Support\Facades\View;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
    }

    public function boot(): void
    {
        $hotel = null;

        View::composer(['layouts.web', 'layouts.admin', 'web.contacto'], function ($view) use (&$hotel) {
        $hotel ??= Hotel::first();
            $view->with('hotelSitio', $hotel);
        });

        $this->app->singleton(\App\Services\CalificacionService::class);
    }
}
