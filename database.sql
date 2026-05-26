-- ============================================================
-- Campus Gebeta — Full Database Schema (v2 with Role System)
-- ============================================================
CREATE DATABASE IF NOT EXISTS campus_gebeta
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE campus_gebeta;

-- ── Users ────────────────────────────────────────────────────
-- Roles: student | seller | lecturer | admin
-- Status: active | suspended
CREATE TABLE IF NOT EXISTS users (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    name           VARCHAR(100)  NOT NULL,
    email          VARCHAR(100)  NOT NULL UNIQUE,
    password       VARCHAR(255)  NOT NULL,
    role           ENUM('student','seller','lecturer','admin') DEFAULT 'student',
    status         ENUM('active','suspended') DEFAULT 'active',
    wallet_balance DECIMAL(10,2) DEFAULT 0.00,
    created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Default admin user (password: 1212)
INSERT INTO users (name, email, password, role, status)
VALUES ('Admin', 'admin@campusgebeta.com',
        '$2y$10$5boPe7xQylcplR0re3LLoOPgumIc8s8FJIk7LPUYuG.F/WV42EZo.', 'admin', 'active')
ON DUPLICATE KEY UPDATE email = email;

-- ── Menu Items ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS menu_items (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    name         VARCHAR(100) NOT NULL,
    description  TEXT,
    price        DECIMAL(10,2) NOT NULL,
    image_url    VARCHAR(255),
    category     VARCHAR(50),
    is_available BOOLEAN DEFAULT TRUE,
    seller_id    INT DEFAULT NULL,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (seller_id) REFERENCES users(id) ON DELETE SET NULL
);

-- ── Menu Item Ratings ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS menu_item_ratings (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    menu_item_id INT NOT NULL,
    user_id      INT NOT NULL,
    rating       TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment      TEXT,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY unique_user_rating (menu_item_id, user_id)
);

-- ── Orders ───────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS orders (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    user_id      INT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    status       ENUM('Pending','Preparing','Ready','Served','Cancelled') DEFAULT 'Pending',
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Order Items ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS order_items (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    order_id     INT NOT NULL,
    menu_item_id INT NOT NULL,
    quantity     INT NOT NULL,
    price        DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id)     REFERENCES orders(id)     ON DELETE CASCADE,
    FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE CASCADE
);

-- ── Marketplace Items (Gebeta Market) ────────────────────────
-- Posted by sellers or admins only (enforced at app level)
CREATE TABLE IF NOT EXISTS marketplace_items (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    title       VARCHAR(150) NOT NULL,
    description TEXT,
    price       DECIMAL(10,2) NOT NULL,
    category    VARCHAR(50),
    image_url   VARCHAR(255),
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Notices (Noticeboard) ────────────────────────────────────
-- Announcements & Events: admins + lecturers only
-- Lost & Found: all logged-in users
CREATE TABLE IF NOT EXISTS notices (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT NOT NULL,
    type       ENUM('event','lost_found','announcement') DEFAULT 'announcement',
    title      VARCHAR(150) NOT NULL,
    content    TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── User Favorites ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_favorites (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    user_id      INT NOT NULL,
    menu_item_id INT NOT NULL,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)      REFERENCES users(id)      ON DELETE CASCADE,
    FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE CASCADE,
    UNIQUE KEY unique_favorite (user_id, menu_item_id)
);

-- ── Wallet Transactions ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS wallet_transactions (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    amount      DECIMAL(10,2) NOT NULL,
    type        ENUM('credit','debit') NOT NULL,
    description VARCHAR(255) NOT NULL,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Meal Plans ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS meal_plans (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    description   TEXT,
    price         DECIMAL(10,2) NOT NULL,
    meals_per_week INT NOT NULL,
    duration_days  INT DEFAULT 30,
    created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ── User Meal Plans ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_meal_plans (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT NOT NULL,
    plan_id         INT NOT NULL,
    meals_remaining INT NOT NULL,
    start_date      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    end_date        DATETIME NOT NULL,
    status          ENUM('active','expired') DEFAULT 'active',
    FOREIGN KEY (user_id)  REFERENCES users(id)       ON DELETE CASCADE,
    FOREIGN KEY (plan_id)  REFERENCES meal_plans(id)  ON DELETE CASCADE
);

-- ============================================================
-- MIGRATION: Run this block if upgrading an EXISTING database
-- ============================================================
-- ALTER TABLE users MODIFY COLUMN role ENUM('student','seller','lecturer','admin') DEFAULT 'student';
-- ALTER TABLE users ADD COLUMN status ENUM('active','suspended') DEFAULT 'active' AFTER role;
ALTER TABLE users
    MODIFY COLUMN role ENUM('student','seller','lecturer','admin') DEFAULT 'student',
    ADD COLUMN IF NOT EXISTS status ENUM('active','suspended') DEFAULT 'active' AFTER role,
    ADD COLUMN IF NOT EXISTS wallet_balance DECIMAL(10,2) DEFAULT 0.00 AFTER status;

ALTER TABLE menu_items
    ADD COLUMN IF NOT EXISTS seller_id INT DEFAULT NULL AFTER is_available;

-- ============================================================
-- STARTER DATA: Makes a fresh import show real content
-- Demo logins:
--   Admin:   admin@campusgebeta.com / 1212
--   Student: student@campusgebeta.com / student123
--   Seller:  seller@campusgebeta.com / seller123
-- ============================================================

-- Demo users
INSERT INTO users (name, email, password, role, status, wallet_balance)
SELECT 'Demo Student', 'student@campusgebeta.com',
       '$2y$10$70iFWMP76NyyOQ0y/lKbL.pl65xLkHHAx94KHiQFUakA3.egqm4De',
       'student', 'active', 2500.00
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'student@campusgebeta.com');

INSERT INTO users (name, email, password, role, status, wallet_balance)
SELECT 'Main Campus Cafe', 'seller@campusgebeta.com',
       '$2y$10$PjF.E4awaqbwkJ.XdsSkBej9XyiB8oNmjJAbir2iVHSeVPINQ..66',
       'seller', 'active', 0.00
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'seller@campusgebeta.com');

INSERT INTO users (name, email, password, role, status, wallet_balance)
SELECT 'Library Coffee Spot', 'coffee@campusgebeta.com',
       '$2y$10$PjF.E4awaqbwkJ.XdsSkBej9XyiB8oNmjJAbir2iVHSeVPINQ..66',
       'seller', 'active', 0.00
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'coffee@campusgebeta.com');

SET @student_id := (SELECT id FROM users WHERE email = 'student@campusgebeta.com' LIMIT 1);
SET @seller_id := (SELECT id FROM users WHERE email = 'seller@campusgebeta.com' LIMIT 1);
SET @coffee_seller_id := (SELECT id FROM users WHERE email = 'coffee@campusgebeta.com' LIMIT 1);

-- Demo menu items
INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Tibs Special', 'Tender sauteed beef with injera, awaze, tomato, and fresh herbs.', 180.00,
       'https://images.unsplash.com/photo-1544025162-d76694265947?q=80&w=1200',
       'Lunch', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Tibs Special' AND seller_id = @seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Veggie Firfir', 'Spiced injera strips tossed in rich shiro sauce and served warm.', 95.00,
       'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?q=80&w=1200',
       'Breakfast', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Veggie Firfir' AND seller_id = @seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Chicken Burger', 'Grilled chicken, crisp lettuce, tomato, and house sauce on a toasted bun.', 145.00,
       'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?q=80&w=1200',
       'Fast Food', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Chicken Burger' AND seller_id = @seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Pasta Be Siga', 'Pasta with rich meat sauce, vegetables, and a light chili finish.', 130.00,
       'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?q=80&w=1200',
       'Lunch', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Pasta Be Siga' AND seller_id = @seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Macchiato', 'Campus favorite espresso with steamed milk, served hot and smooth.', 45.00,
       'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?q=80&w=1200',
       'Drinks', TRUE, @coffee_seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Macchiato' AND seller_id = @coffee_seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Fresh Mango Juice', 'Freshly blended mango juice with no artificial flavor.', 65.00,
       'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?q=80&w=1200',
       'Drinks', TRUE, @coffee_seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Fresh Mango Juice' AND seller_id = @coffee_seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Chechebsa', 'Soft flatbread pieces mixed with spiced butter and berbere.', 85.00,
       'https://images.unsplash.com/photo-1551183053-bf91a1d81141?q=80&w=1200',
       'Breakfast', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Chechebsa' AND seller_id = @seller_id);

INSERT INTO menu_items (name, description, price, image_url, category, is_available, seller_id)
SELECT 'Campus Combo Plate', 'Rice, salad, vegetables, and grilled meat in one filling plate.', 160.00,
       'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?q=80&w=1200',
       'Combo', TRUE, @seller_id
WHERE NOT EXISTS (SELECT 1 FROM menu_items WHERE name = 'Campus Combo Plate' AND seller_id = @seller_id);

-- Demo ratings and favorites
INSERT INTO menu_item_ratings (menu_item_id, user_id, rating, comment)
SELECT mi.id, @student_id, 5, 'Fresh, hot, and ready fast.'
FROM menu_items mi
WHERE mi.name = 'Tibs Special'
  AND NOT EXISTS (
      SELECT 1 FROM menu_item_ratings r
      WHERE r.menu_item_id = mi.id AND r.user_id = @student_id
  );

INSERT INTO menu_item_ratings (menu_item_id, user_id, rating, comment)
SELECT mi.id, @student_id, 4, 'Good portion for the price.'
FROM menu_items mi
WHERE mi.name = 'Chicken Burger'
  AND NOT EXISTS (
      SELECT 1 FROM menu_item_ratings r
      WHERE r.menu_item_id = mi.id AND r.user_id = @student_id
  );

INSERT INTO menu_item_ratings (menu_item_id, user_id, rating, comment)
SELECT mi.id, @student_id, 5, 'Perfect between classes.'
FROM menu_items mi
WHERE mi.name = 'Macchiato'
  AND NOT EXISTS (
      SELECT 1 FROM menu_item_ratings r
      WHERE r.menu_item_id = mi.id AND r.user_id = @student_id
  );

INSERT INTO user_favorites (user_id, menu_item_id)
SELECT @student_id, mi.id
FROM menu_items mi
WHERE mi.name IN ('Tibs Special', 'Macchiato')
  AND NOT EXISTS (
      SELECT 1 FROM user_favorites f
      WHERE f.user_id = @student_id AND f.menu_item_id = mi.id
  );

-- Demo meal plans
INSERT INTO meal_plans (name, description, price, meals_per_week, duration_days)
SELECT 'Silver Plan', 'Enjoy 5 lunches per week at any campus cafeteria.', 500.00, 5, 30
WHERE NOT EXISTS (SELECT 1 FROM meal_plans WHERE name = 'Silver Plan');

INSERT INTO meal_plans (name, description, price, meals_per_week, duration_days)
SELECT 'Gold Plan', 'Enjoy 10 meals, lunch or dinner, per week.', 950.00, 10, 30
WHERE NOT EXISTS (SELECT 1 FROM meal_plans WHERE name = 'Gold Plan');

INSERT INTO meal_plans (name, description, price, meals_per_week, duration_days)
SELECT 'Platinum Plan', 'Unlimited dining up to 21 meals per week.', 1800.00, 21, 30
WHERE NOT EXISTS (SELECT 1 FROM meal_plans WHERE name = 'Platinum Plan');

-- Demo wallet history
INSERT INTO wallet_transactions (user_id, amount, type, description)
SELECT @student_id, 2500.00, 'credit', 'Initial demo wallet balance'
WHERE NOT EXISTS (
    SELECT 1 FROM wallet_transactions
    WHERE user_id = @student_id AND description = 'Initial demo wallet balance'
);
