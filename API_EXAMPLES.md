# أمثلة API — AH AI v0.5.2

## تسجيل حساب
```bash
curl -X POST http://127.0.0.1:8000/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"demo@example.com","password":"change-this-password"}'
```

## تسجيل الدخول
```bash
curl -X POST http://127.0.0.1:8000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"demo@example.com","password":"change-this-password"}'
```

## بدء محادثة
```bash
curl -X POST http://127.0.0.1:8000/chat \
  -H "Authorization: Bearer PASTE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"message":"أهلًا AH AI"}'
```

## متابعة نفس المحادثة
استخدم `conversation_id` الذي رجع من أول رسالة:
```bash
curl -X POST http://127.0.0.1:8000/chat \
  -H "Authorization: Bearer PASTE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"message":"كمل من فضلك","conversation_id":1}'
```

## عرض المحادثات والرسائل
```bash
curl http://127.0.0.1:8000/conversations -H "Authorization: Bearer PASTE_TOKEN_HERE"
curl http://127.0.0.1:8000/conversations/1/messages -H "Authorization: Bearer PASTE_TOKEN_HERE"
```

## إعادة تسمية أو حذف محادثة
```bash
curl -X PATCH http://127.0.0.1:8000/conversations/1 \
  -H "Authorization: Bearer PASTE_TOKEN_HERE" \
  -H "Content-Type: application/json" -d '{"title":"محادثتي"}'

curl -X DELETE http://127.0.0.1:8000/conversations/1 \
  -H "Authorization: Bearer PASTE_TOKEN_HERE"
```
