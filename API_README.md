# Gari API - Deployed Endpoints (Postman/cURL Ready)

Base URL: https://gari.fly.dev
Content-Type: application/json unless noted

## Health
```
curl -s https://gari.fly.dev/health
```

## Auth
- Login
```
curl -s -X POST https://gari.fly.dev/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"user@example.com","password":"secret"}'
```
Response: { accessToken, refreshToken }

- Register
```
curl -s -X POST https://gari.fly.dev/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"new@example.com","password":"secret123","name":"New User"}'
```

- Refresh
```
curl -s -X POST https://gari.fly.dev/auth/refresh \
  -H 'Content-Type: application/json' \
  -d '{"refreshToken":"<REFRESH_TOKEN>"}'
```

Save accessToken to use as: Authorization: Bearer <accessToken>

## Users (requires Bearer)
- Me
```
curl -s https://gari.fly.dev/users/me \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```

## Lookups & Cars
- Fuel types (Bearer)
```
curl -s https://gari.fly.dev/cars/fuel-types \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Body types (Bearer)
```
curl -s https://gari.fly.dev/cars/body-types \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Drive wheels (Bearer)
```
curl -s https://gari.fly.dev/cars/drive-wheels \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Filter cars (Bearer)
```
curl -s "https://gari.fly.dev/cars/filter/<MAKE_ID>/<MODEL_ID>?page=1&limit=20" \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Makes (Bearer)
```
curl -s https://gari.fly.dev/makes \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Models for a make (Bearer)
```
curl -s https://gari.fly.dev/models/<MAKE_ID> \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```

## Auctions (requires Bearer)
- List auctions
```
curl -s "https://gari.fly.dev/auctions?page=1&limit=20" \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Create auction
```
curl -s -X POST https://gari.fly.dev/auctions \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -H 'Content-Type: application/json' \
  -d '{
    "carId":"<CAR_UUID>",
    "startTime":"2025-10-23T12:00:00Z",
    "endTime":"2025-10-24T12:00:00Z",
    "startingBid":20000
  }'
```

## Bids (requires Bearer)
- Place bid
```
curl -s -X POST https://gari.fly.dev/auctions/<AUCTION_ID>/bids \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -H 'Content-Type: application/json' \
  -d '{"amount":20500}'
```

## Payments (requires Bearer)
- Create payment
```
curl -s -X POST https://gari.fly.dev/payments \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -H 'Content-Type: application/json' \
  -d '{"amount":1000,"currency":"USD"}'
```

## Assets (requires Bearer)
- Upload asset (multipart)
```
curl -s -X POST https://gari.fly.dev/assets/upload \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -F file=@/path/to/image.jpg
```

## Comments
- List comments for a car (public)
```
curl -s https://gari.fly.dev/cars/<CAR_ID>/comments
```
- Create comment (Bearer)
```
curl -s -X POST https://gari.fly.dev/cars/<CAR_ID>/comments \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -H 'Content-Type: application/json' \
  -d '{"text":"Great car!"}'
```

## Favourites (requires Bearer)
- List favourites for user
```
curl -s https://gari.fly.dev/users/<USER_ID>/favourites \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```
- Add favourite
```
curl -s -X POST https://gari.fly.dev/users/<USER_ID>/favourites \
  -H 'Authorization: Bearer <ACCESS_TOKEN>' \
  -H 'Content-Type: application/json' \
  -d '{"carId":"<CAR_ID>"}'
```
- Remove favourite (if supported)
```
curl -s -X DELETE "https://gari.fly.dev/users/<USER_ID>/favourites?carId=<CAR_ID>" \
  -H 'Authorization: Bearer <ACCESS_TOKEN>'
```

## Search (public)
```
curl -s "https://gari.fly.dev/search?q=camry&page=1&limit=20"
```

## WebSocket Bidding (requires Bearer token)
```
wss://gari.fly.dev/ws/auctions/<AUCTION_ID>?token=<ACCESS_TOKEN>
```
Client sends: {"amount":20500}
Receives: {"type":"join"} | {"type":"bid",...} | {"type":"reject",...}
