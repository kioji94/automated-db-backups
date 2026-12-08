// seed.js - Insert sample data so there is something to back up.
// Usage: mongosh "mongodb://localhost:27017/appdb" scripts/seed.js
// (run it again to add another batch; _ids are random)

const appdb = db.getSiblingDB('appdb');

const now = new Date();

const users = [];
for (let i = 1; i <= 50; i++) {
  users.push({
    username: `user_${Math.random().toString(36).slice(2, 10)}`,
    email: `user${i}@example.com`,
    createdAt: now,
  });
}
appdb.users.insertMany(users);

const products = [];
for (let i = 1; i <= 20; i++) {
  products.push({
    name: `Product ${i}`,
    price: Math.round(Math.random() * 9000) / 100 + 1,
    inStock: Math.random() > 0.2,
    createdAt: now,
  });
}
appdb.products.insertMany(products);

print(`users:    ${appdb.users.countDocuments({})}`);
print(`products: ${appdb.products.countDocuments({})}`);
