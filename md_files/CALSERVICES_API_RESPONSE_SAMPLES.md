# CALSERVICES — REAL PRODUCTION API RESPONSE SAMPLES

**Environment:** Production VPS (`187.52.121.98` / `customer.caldimservices.online`)  
**Purpose:** Authoritative JSON response snapshots captured from production probes and serializer definitions.  
**Sanitization:** All tokens, OTP codes, and PII have been replaced with standard sanitized placeholders.

---

## 1. AUTHENTICATION MODULE

### 1.1 OTP Request: `POST /api/auth/customer/otp/request/`
```json
{
  "success": true,
  "data": {
    "resend_after_seconds": 60,
    "dev_otp": "718293"
  },
  "error": null,
  "meta": {}
}
```

### 1.2 OTP Verify (Success): `POST /api/auth/customer/otp/verify/`
```json
{
  "success": true,
  "data": {
    "is_new_customer": false,
    "profile_complete": true,
    "auth_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxNDIsImV4cCI6MTc1NjA0MDAwMCwiZW1haWwiOiJjdXN0b21lckBleGFtcGxlLmNvbSJ9.sanitized_signature",
    "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxNDIsImV4cCI6MTc1NjY0NDgwMCwidG9rZW5fdHlwZSI6InJlZnJlc2gifQ.sanitized_signature",
    "access": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxNDIsImV4cCI6MTc1NjA0MDAwMCwiZW1haWwiOiJjdXN0b21lckBleGFtcGxlLmNvbSJ9.sanitized_signature",
    "refresh": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxNDIsImV4cCI6MTc1NjY0NDgwMCwidG9rZW5fdHlwZSI6InJlZnJlc2gifQ.sanitized_signature",
    "customer_id": 142,
    "phone": "9876543210",
    "email": "customer@example.com",
    "user": {
      "id": "142",
      "username": "cust_9876543210",
      "email": "customer@example.com",
      "first_name": "Ramesh",
      "last_name": "Kumar",
      "role": "customer",
      "company": null,
      "company_name": "",
      "company_domain": "",
      "company_schema": "",
      "bio": "",
      "phone": "9876543210",
      "timezone": "UTC",
      "language": "en",
      "avatar_url": null,
      "two_fa_enabled": false,
      "company_permissions": null,
      "employee_country": "IN",
      "company_country": "IN",
      "company_region": "IN",
      "companyCountry": "IN",
      "primaryCountry": "IN",
      "employee_roles": [],
      "company_currency": "INR",
      "company_currency_symbol": "₹",
      "is_care_agent": false,
      "care_role": null
    }
  },
  "error": null,
  "meta": {}
}
```

### 1.3 OTP Verify (Invalid OTP - 400 Bad Request): `POST /api/auth/customer/otp/verify/`
```json
{
  "success": false,
  "error": {
    "code": "INVALID_OTP",
    "message": "Invalid OTP code. 2 attempt(s) remaining.",
    "attempts_remaining": 2
  }
}
```

### 1.4 Complete Profile: `POST /api/auth/customer/profile/complete/`
```json
{
  "success": true,
  "data": {
    "customer_id": 142,
    "profile_complete": true,
    "user": {
      "id": "142",
      "username": "cust_9876543210",
      "email": "ramesh.kumar@example.com",
      "first_name": "Ramesh",
      "last_name": "Kumar",
      "role": "customer",
      "phone": "9876543210"
    }
  },
  "error": null,
  "meta": {}
}
```

### 1.5 Authenticated User Profile: `GET /api/auth/me/`
```json
{
  "id": "142",
  "username": "cust_9876543210",
  "email": "customer@example.com",
  "first_name": "Ramesh",
  "last_name": "Kumar",
  "role": "customer",
  "company": null,
  "company_name": "",
  "company_domain": "",
  "company_schema": "",
  "bio": "",
  "phone": "9876543210",
  "timezone": "UTC",
  "language": "en",
  "avatar_url": null,
  "two_fa_enabled": false,
  "company_permissions": null,
  "employee_country": "IN",
  "company_country": "IN",
  "company_region": "IN",
  "companyCountry": "IN",
  "primaryCountry": "IN",
  "employee_roles": [],
  "company_currency": "INR",
  "company_currency_symbol": "₹",
  "is_care_agent": false,
  "care_role": null
}
```

---

## 2. CATALOG & SERVICE ZONE MODULE

### 2.1 Catalog Categories: `GET /api/catalog/categories/`
```json
{
  "success": true,
  "data": [
    {
      "id": 15,
      "name": "AC & Appliance",
      "slug": "ac_appliance",
      "icon": "Wind",
      "image": "/mockups/category_appliance.png",
      "description": "Air conditioner jet servicing, refrigerators, washing machines, microwaves & TVs",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 3,
      "desc": "Air conditioner jet servicing, refrigerators, washing machines, microwaves & TVs",
      "jobs": "10K+"
    },
    {
      "id": 16,
      "name": "Electrician, Plumber & Carpenter",
      "slug": "electrician_plumber_carpenter",
      "icon": "Zap",
      "image": "/mockups/category_home_transport.png",
      "description": "Certified electricians, plumbers, and carpenters for fast home repairs",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 4,
      "desc": "Certified electricians, plumbers, and carpenters for fast home repairs",
      "jobs": "10K+"
    },
    {
      "id": 18,
      "name": "Farm-Fresh Vegetables & Groceries",
      "slug": "vegetables_groceries",
      "icon": "Carrot",
      "image": "/mockups/vegetables_realistic.png",
      "description": "Daily farm-fresh produce delivered to your doorstep in 8-15 minutes",
      "rating": "4.9",
      "jobs_count_str": "50K+",
      "is_active": true,
      "sort_order": 1,
      "desc": "Daily farm-fresh produce delivered to your doorstep in 8-15 minutes",
      "jobs": "50K+"
    },
    {
      "id": 12,
      "name": "Goods & Transport",
      "slug": "goods_transports",
      "icon": "Truck",
      "image": "/mockups/category_goods_transports.png",
      "description": "Mini trucks, packers & movers, and 2-wheeler couriers",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 2,
      "desc": "Mini trucks, packers & movers, and 2-wheeler couriers",
      "jobs": "10K+"
    },
    {
      "id": 13,
      "name": "Home Cleaning",
      "slug": "home_cleaning",
      "icon": "Sparkles",
      "image": "/mockups/carpet_top_new.png",
      "description": "Full home deep cleaning, bathrooms, kitchen, sofas, and carpets",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 5,
      "desc": "Full home deep cleaning, bathrooms, kitchen, sofas, and carpets",
      "jobs": "10K+"
    },
    {
      "id": 17,
      "name": "Mason & Construction",
      "slug": "mason_construction",
      "icon": "Hammer",
      "image": "/mockups/brick_wall_construction_red.jpg",
      "description": "Wall construction, brick work, tile laying, plastering & demolition",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 7,
      "desc": "Wall construction, brick work, tile laying, plastering & demolition",
      "jobs": "10K+"
    },
    {
      "id": 19,
      "name": "Painting & Waterproofing",
      "slug": "painting_waterproofing",
      "icon": "PaintRoller",
      "image": "/mockups/service_maintenance.png",
      "description": "Interior painting, exterior weatherproofing, wall textures & roof waterproofing",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 8,
      "desc": "Interior painting, exterior weatherproofing, wall textures & roof waterproofing",
      "jobs": "10K+"
    },
    {
      "id": 14,
      "name": "Pest Control",
      "slug": "pest_control",
      "icon": "ShieldAlert",
      "image": "/mockups/pest_control_header.jpg",
      "description": "Cockroach, termite, ant, bedbug & rodent management solutions",
      "rating": "4.8",
      "jobs_count_str": "10K+",
      "is_active": true,
      "sort_order": 6,
      "desc": "Cockroach, termite, ant, bedbug & rodent management solutions",
      "jobs": "10K+"
    }
  ]
}
```

---

### 2.2 Farm-Fresh Vegetables: `GET /api/catalog/services/?category_id=18`
```json
{
  "success": true,
  "data": [
    {
      "id": 228,
      "category": 18,
      "category_slug": "vegetables_groceries",
      "name": "Beetroot",
      "slug": "veg-beetroot",
      "description": "Fresh organic beetroot rich in iron and essential minerals",
      "price": "45.00",
      "duration": "8 MINS",
      "image": "/media/catalog/catalog_458e0083382547608b7f87b613d388d9.webp",
      "popular": true,
      "tag": "Fresh",
      "includes": [
        "Complete inspection & diagnostics for Beetroot",
        "Standard servicing using professional tools",
        "Post-service functionality and safety check"
      ],
      "excludes": [],
      "payment_policy": "BOTH",
      "faqs": [
        {
          "q": "Is warranty included for this service?",
          "a": "Yes, standard 30-day service warranty covers all workmanship."
        }
      ],
      "sort_order": 1,
      "tools": [
        "Professional grade safety & service kit",
        "Digital testing equipment",
        "Protective work covers"
      ],
      "ready": [
        "Continuous power supply",
        "Working water connection",
        "Service area accessible and cleared"
      ],
      "service_id": 50,
      "service_name": "Farm-Fresh Vegetable",
      "service_slug": "vegetables",
      "service_description": "100% farm-fresh, organic local vegetables harvested daily and delivered in 8-15 minutes",
      "service_customization": {},
      "service_sort_order": 1,
      "service_image": "/mockups/vegetables_realistic.png"
    },
    {
      "id": 230,
      "category": 18,
      "category_slug": "vegetables_groceries",
      "name": "Tomato (Naattu Thakkali)",
      "slug": "veg-tomato",
      "description": "Naturally ripened country tomatoes rich in Lycopene",
      "price": "38.00",
      "duration": "8 MINS",
      "image": "/media/catalog/catalog_b8a9128f.webp",
      "popular": true,
      "tag": "Daily Essential",
      "includes": ["Cleaned and graded"],
      "excludes": [],
      "payment_policy": "BOTH",
      "faqs": [],
      "sort_order": 2,
      "tools": [],
      "ready": [],
      "service_id": 50,
      "service_name": "Farm-Fresh Vegetable",
      "service_slug": "vegetables",
      "service_description": "100% farm-fresh, organic local vegetables harvested daily and delivered in 8-15 minutes",
      "service_customization": {},
      "service_sort_order": 1,
      "service_image": "/mockups/vegetables_realistic.png"
    }
  ],
  "currency": "INR",
  "currency_symbol": "₹"
}
```

---

### 2.3 Service Zone Check: `POST /api/settings/service-zones/check/`
```json
{
  "in_zone": true,
  "service_allowed": true,
  "zone": {
    "id": 2,
    "name": "hosur"
  },
  "available_services": [
    "ac-gas-refill",
    "ac-installation",
    "ac-repair",
    "ac-service-cleaning",
    "ants-bed-bugs-control",
    "bathroom-cleaning",
    "brick-block-work",
    "carpentry",
    "cockroach-control",
    "electrician",
    "exterior-painting",
    "full-home-deep-clean",
    "full-house-cleaning",
    "full-house-construction",
    "groceries",
    "home-construction",
    "interior-painting",
    "kitchen-cleaning",
    "microwave",
    "packers-movers",
    "plastering-wall-repair",
    "plumbing",
    "refrigerator",
    "sofa-cleaning",
    "termite-control",
    "texture-decor",
    "truck",
    "tv-display",
    "two-wheeler",
    "vegetables",
    "wall-breaking-demolition",
    "wall-partition-construction",
    "washing-machine",
    "waterproofing",
    "wood-metal"
  ],
  "error_code": "",
  "message": "Service available in hosur.",
  "open_access": false
}
```

---

## 3. BOOKINGS & ORDERS MODULE

### 3.1 Create Booking: `POST /api/booking/`
```json
{
  "success": true,
  "data": {
    "id": 5021,
    "request_id": "SR-5021",
    "status": "new_request",
    "payment_status": "pending",
    "total_amount": 498.00,
    "preferred_date": "2026-08-25",
    "preferred_time": "10:00 AM - 01:00 PM",
    "customer_name": "Ramesh Kumar",
    "phone": "9876543210"
  },
  "message": "Booking created successfully."
}
```

---

### 3.2 My Bookings List: `GET /api/booking/my-bookings/`
```json
{
  "success": true,
  "data": [
    {
      "id": 5021,
      "request_id": "SR-5021",
      "customer_name": "Ramesh Kumar",
      "phone": "9876543210",
      "email": "customer@example.com",
      "service_category": "vegetables_groceries",
      "service_category_display": "Farm-Fresh Vegetables & Groceries",
      "issue_title": "Daily Vegetable Delivery",
      "description": "Beetroot 2kg, Tomato 1kg",
      "address": "Flat 402, Sunshine Apts, Indiranagar, Bengaluru - 560038",
      "preferred_date": "2026-08-25",
      "preferred_time": "10:00 AM - 01:00 PM",
      "status": "on_the_way",
      "status_display": "On The Way",
      "priority": "normal",
      "priority_display": "Normal",
      "payment_method": "ONLINE",
      "payment_method_display": "Online Payment",
      "payment_status": "paid",
      "payment_status_display": "Paid",
      "total_amount": 498.00,
      "base_amount": 498.00,
      "extension_amount": 0.0,
      "cart_data": [
        {
          "id": 228,
          "name": "Beetroot",
          "price": 45.0,
          "quantity": 2
        }
      ],
      "transaction_id": "pay_Qz8917263541",
      "invoice_id": "INV-2026-05021",
      "technician": {
        "name": "Venkatesh S",
        "phone": "9123456780",
        "photo": "/mockups/technician_avatar.jpg",
        "rating": 4.9,
        "latitude": 12.9734,
        "longitude": 77.5912,
        "location_name": "Indiranagar 100ft Road",
        "last_seen_at": "2026-08-24T10:30:00Z",
        "workforce_job_id": "WF-9812"
      },
      "technician_name": "Venkatesh S",
      "technician_phone": "9123456780",
      "technician_photo": "/mockups/technician_avatar.jpg",
      "technician_rating": 4.9,
      "workforce_job_id": "WF-9812",
      "external_assignment_id": null,
      "start_otp": "482910",
      "tracking_token": "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d",
      "active_extension": null,
      "latest_reschedule": null,
      "available_actions": {
        "can_cancel": true,
        "can_reschedule": true,
        "can_track": true,
        "can_retry_payment": false,
        "can_download_invoice": true,
        "can_provide_feedback": false,
        "can_raise_complaint": true
      },
      "created_at": "2026-08-24T10:00:00Z",
      "updated_at": "2026-08-24T10:30:00Z"
    }
  ]
}
```

---

## 4. PAYMENT MODULE

### 4.1 Create Payment Order: `POST /api/v1/payment/order/`
```json
{
  "success": true,
  "data": {
    "order_id": "order_Qz918kals810",
    "amount": 49800,
    "currency": "INR",
    "mode": "live",
    "razorpay_key_id": "rzp_live_caldimservices",
    "request_id": "SR-5021",
    "customer_name": "Ramesh Kumar",
    "prefill_email": "customer@example.com",
    "prefill_contact": "9876543210"
  },
  "message": "Payment order created successfully."
}
```

---

## 5. LIVE TRACKING & WEBSOCKET MODULE

### 5.1 Real-Time Snapshot Payload (`initial_state` / REST fallback)
```json
{
  "booking_id": 5021,
  "request_id": "SR-5021",
  "job_id": 5021,
  "status": "on_the_way",
  "is_accepted": true,
  "tracking_available": true,
  "technician_assigned": true,
  "technician_accepted": true,
  "service_category": "vegetables_groceries",
  "issue_title": "Daily Vegetable Delivery",
  "description": "Beetroot 2kg, Tomato 1kg",
  "customer_name": "Ramesh Kumar",
  "phone": "9876543210",
  "created_at": "2026-08-24T10:00:00Z",
  "preferred_date": "2026-08-25",
  "preferred_time": "10:00 AM - 01:00 PM",
  "total_amount": 498.0,
  "payment_method": "ONLINE",
  "payment_status": "paid",
  "cart_data": [
    {
      "id": 228,
      "name": "Beetroot",
      "price": 45.0,
      "quantity": 2
    }
  ],
  "vendor": {
    "id": 1,
    "name": "CalServices",
    "verified": true,
    "phone": null
  },
  "service_location": {
    "address": "Flat 402, Sunshine Apts, Indiranagar, Bengaluru",
    "latitude": 12.9716,
    "longitude": 77.5946
  },
  "destination": {
    "address": "Flat 402, Sunshine Apts, Indiranagar, Bengaluru",
    "latitude": 12.9716,
    "longitude": 77.5946
  },
  "technician": {
    "id": "WF-9812",
    "job_id": "WF-9812",
    "name": "Venkatesh S",
    "phone": null,
    "rating": 4.9,
    "photo": "/mockups/technician_avatar.jpg",
    "latitude": 12.9734,
    "longitude": 77.5912,
    "heading": 120.0,
    "speed": 18.5,
    "status": "on_the_way",
    "eta_minutes": 8,
    "distance_km": 1.4,
    "jobs_completed": 142,
    "current_location_name": "Indiranagar 100ft Road",
    "updated_at": "2026-08-24T10:30:00Z"
  },
  "technician_location": {
    "latitude": 12.9734,
    "longitude": 77.5912,
    "heading": 120.0,
    "speed": 18.5,
    "accuracy": null,
    "freshness": "LIVE"
  },
  "freshness": "LIVE",
  "distance_m": 1400,
  "distance_km": 1.4,
  "eta_seconds": 480,
  "eta_minutes": 8,
  "start_otp": "482910",
  "tracking_token": null
}
```
