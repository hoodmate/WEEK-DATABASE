-- =====================================================
-- E-COMMERCE STORE DATABASE MANAGEMENT SYSTEM
-- =====================================================
-- This database supports a full-featured online store with:
-- - User management and authentication
-- - Product catalog with categories
-- - Shopping cart functionality
-- - Order processing and tracking
-- - Customer reviews and ratings
-- - Multiple shipping addresses per user
-- =====================================================

-- Create the database
CREATE DATABASE IF NOT EXISTS ecommerce_store;
USE ecommerce_store;

-- =====================================================
-- USERS TABLE
-- Stores customer information and authentication data
-- =====================================================
CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone VARCHAR(20),
    date_of_birth DATE,
    gender ENUM('Male', 'Female', 'Other'),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT chk_email_format CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT chk_phone_format CHECK (phone REGEXP '^[+]?[0-9]{10,15}$')
);

-- =====================================================
-- ADDRESSES TABLE
-- One-to-Many relationship with Users
-- Each user can have multiple shipping addresses
-- =====================================================
CREATE TABLE addresses (
    address_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    address_type ENUM('Home', 'Work', 'Other') DEFAULT 'Home',
    street_address VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state_province VARCHAR(100) NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    country VARCHAR(100) NOT NULL DEFAULT 'United States',
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign Key Constraint
    CONSTRAINT fk_addresses_user FOREIGN KEY (user_id) REFERENCES users(user_id) 
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- =====================================================
-- CATEGORIES TABLE
-- Hierarchical product categorization
-- =====================================================
CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    parent_category_id INT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Self-referencing Foreign Key for hierarchical categories
    CONSTRAINT fk_categories_parent FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- =====================================================
-- PRODUCTS TABLE
-- One-to-Many relationship with Categories
-- =====================================================
CREATE TABLE products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL,
    cost_price DECIMAL(10, 2),
    sku VARCHAR(100) NOT NULL UNIQUE,
    stock_quantity INT NOT NULL DEFAULT 0,
    min_stock_level INT DEFAULT 10,
    weight DECIMAL(8, 2),
    dimensions VARCHAR(50),
    brand VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    featured BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT chk_price_positive CHECK (price > 0),
    CONSTRAINT chk_stock_non_negative CHECK (stock_quantity >= 0),
    CONSTRAINT chk_cost_price_positive CHECK (cost_price IS NULL OR cost_price > 0),
    
    -- Foreign Key Constraint
    CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- =====================================================
-- ORDERS TABLE
-- One-to-Many relationship with Users
-- =====================================================
CREATE TABLE orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    order_number VARCHAR(50) NOT NULL UNIQUE,
    order_status ENUM('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled', 'Refunded') DEFAULT 'Pending',
    payment_status ENUM('Pending', 'Paid', 'Failed', 'Refunded') DEFAULT 'Pending',
    payment_method ENUM('Credit Card', 'Debit Card', 'PayPal', 'Bank Transfer', 'Cash on Delivery'),
    subtotal DECIMAL(10, 2) NOT NULL,
    tax_amount DECIMAL(10, 2) DEFAULT 0,
    shipping_cost DECIMAL(10, 2) DEFAULT 0,
    discount_amount DECIMAL(10, 2) DEFAULT 0,
    total_amount DECIMAL(10, 2) NOT NULL,
    shipping_address_id INT,
    tracking_number VARCHAR(100),
    notes TEXT,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    shipped_date TIMESTAMP NULL,
    delivered_date TIMESTAMP NULL,
    
    -- Constraints
    CONSTRAINT chk_amounts_positive CHECK (
        subtotal >= 0 AND tax_amount >= 0 AND 
        shipping_cost >= 0 AND discount_amount >= 0 AND total_amount >= 0
    ),
    
    -- Foreign Key Constraints
    CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_orders_address FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- =====================================================
-- ORDER_ITEMS TABLE
-- Many-to-Many relationship between Orders and Products
-- Junction table that also stores quantity and price at time of order
-- =====================================================
CREATE TABLE order_items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    total_price DECIMAL(10, 2) NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_quantity_positive CHECK (quantity > 0),
    CONSTRAINT chk_unit_price_positive CHECK (unit_price > 0),
    CONSTRAINT chk_total_price_positive CHECK (total_price > 0),
    
    -- Foreign Key Constraints
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    
    -- Unique constraint to prevent duplicate items in same order
    CONSTRAINT uk_order_product UNIQUE (order_id, product_id)
);

-- =====================================================
-- SHOPPING_CART TABLE
-- Many-to-Many relationship between Users and Products
-- Stores items before they become orders
-- =====================================================
CREATE TABLE shopping_cart (
    cart_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT chk_cart_quantity_positive CHECK (quantity > 0),
    
    -- Foreign Key Constraints
    CONSTRAINT fk_cart_user FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_cart_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- Unique constraint to prevent duplicate items in same user's cart
    CONSTRAINT uk_user_product_cart UNIQUE (user_id, product_id)
);

-- =====================================================
-- REVIEWS TABLE
-- Many-to-Many relationship between Users and Products
-- One user can review multiple products, one product can have multiple reviews
-- =====================================================
CREATE TABLE reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    product_id INT NOT NULL,
    rating INT NOT NULL,
    title VARCHAR(200),
    comment TEXT,
    is_verified_purchase BOOLEAN DEFAULT FALSE,
    helpful_votes INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT chk_rating_range CHECK (rating >= 1 AND rating <= 5),
    CONSTRAINT chk_helpful_votes_non_negative CHECK (helpful_votes >= 0),
    
    -- Foreign Key Constraints
    CONSTRAINT fk_reviews_user FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- Unique constraint to prevent multiple reviews from same user for same product
    CONSTRAINT uk_user_product_review UNIQUE (user_id, product_id)
);

-- =====================================================
-- PAYMENT_METHODS TABLE
-- One-to-Many relationship with Users
-- Stores saved payment methods for users
-- =====================================================
CREATE TABLE payment_methods (
    payment_method_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    method_type ENUM('Credit Card', 'Debit Card', 'PayPal', 'Bank Account') NOT NULL,
    card_last_four VARCHAR(4),
    card_brand VARCHAR(20),
    expiry_month INT,
    expiry_year INT,
    cardholder_name VARCHAR(100),
    is_default BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT chk_expiry_month CHECK (expiry_month IS NULL OR (expiry_month >= 1 AND expiry_month <= 12)),
    CONSTRAINT chk_expiry_year CHECK (expiry_year IS NULL OR expiry_year >= YEAR(CURDATE())),
    CONSTRAINT chk_card_last_four CHECK (card_last_four IS NULL OR LENGTH(card_last_four) = 4),
    
    -- Foreign Key Constraint
    CONSTRAINT fk_payment_methods_user FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- =====================================================
-- PRODUCT_IMAGES TABLE
-- One-to-Many relationship with Products
-- Stores multiple images per product
-- =====================================================
CREATE TABLE product_images (
    image_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    image_url VARCHAR(500) NOT NULL,
    alt_text VARCHAR(200),
    is_primary BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign Key Constraint
    CONSTRAINT fk_product_images_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- =====================================================
-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- =====================================================

-- User-related indexes
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_active ON users(is_active);

-- Address indexes
CREATE INDEX idx_addresses_user ON addresses(user_id);
CREATE INDEX idx_addresses_default ON addresses(user_id, is_default);

-- Product-related indexes
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_sku ON products(sku);
CREATE INDEX idx_products_active ON products(is_active);
CREATE INDEX idx_products_featured ON products(featured);
CREATE INDEX idx_products_price ON products(price);

-- Order-related indexes
CREATE INDEX idx_orders_user ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(order_status);
CREATE INDEX idx_orders_date ON orders(order_date);
CREATE INDEX idx_orders_number ON orders(order_number);

-- Order items indexes
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id);

-- Shopping cart indexes
CREATE INDEX idx_cart_user ON shopping_cart(user_id);
CREATE INDEX idx_cart_product ON shopping_cart(product_id);

-- Review indexes
CREATE INDEX idx_reviews_product ON reviews(product_id);
CREATE INDEX idx_reviews_user ON reviews(user_id);
CREATE INDEX idx_reviews_rating ON reviews(rating);

-- =====================================================
-- TRIGGERS FOR BUSINESS LOGIC
-- =====================================================

-- Trigger to update product stock when order is placed
DELIMITER //
CREATE TRIGGER tr_update_stock_after_order
    AFTER INSERT ON order_items
    FOR EACH ROW
BEGIN
    UPDATE products 
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;
END//
DELIMITER ;

-- Trigger to calculate total_price in order_items
DELIMITER //
CREATE TRIGGER tr_calculate_order_item_total
    BEFORE INSERT ON order_items
    FOR EACH ROW
BEGIN
    SET NEW.total_price = NEW.quantity * NEW.unit_price;
END//
DELIMITER ;

-- Trigger to ensure only one default address per user
DELIMITER //
CREATE TRIGGER tr_ensure_one_default_address
    BEFORE INSERT ON addresses
    FOR EACH ROW
BEGIN
    IF NEW.is_default = TRUE THEN
        UPDATE addresses SET is_default = FALSE WHERE user_id = NEW.user_id;
    END IF;
END//
DELIMITER ;

-- =====================================================
-- SAMPLE DATA INSERTION (Optional - for testing)
-- =====================================================

-- Insert sample categories
INSERT INTO categories (category_name, description) VALUES
('Electronics', 'Electronic devices and accessories'),
('Clothing', 'Apparel and fashion items'),
('Books', 'Physical and digital books'),
('Home & Garden', 'Home improvement and gardening supplies'),
('Sports & Outdoors', 'Sports equipment and outdoor gear');

-- Insert subcategories
INSERT INTO categories (category_name, description, parent_category_id) VALUES
('Smartphones', 'Mobile phones and accessories', 1),
('Laptops', 'Portable computers', 1),
('Men\'s Clothing', 'Clothing for men', 2),
('Women\'s Clothing', 'Clothing for women', 2);

-- Insert sample users
INSERT INTO users (username, email, password_hash, first_name, last_name, phone) VALUES
('john_doe', 'john.doe@email.com', 'hashed_password_123', 'John', 'Doe', '+1234567890'),
('jane_smith', 'jane.smith@email.com', 'hashed_password_456', 'Jane', 'Smith', '+1987654321'),
('bob_wilson', 'bob.wilson@email.com', 'hashed_password_789', 'Bob', 'Wilson', '+1122334455');

-- Insert sample addresses
INSERT INTO addresses (user_id, street_address, city, state_province, postal_code, is_default) VALUES
(1, '123 Main St', 'New York', 'NY', '10001', TRUE),
(1, '456 Work Ave', 'New York', 'NY', '10002', FALSE),
(2, '789 Oak St', 'Los Angeles', 'CA', '90210', TRUE);

-- Insert sample products
INSERT INTO products (category_id, product_name, description, price, sku, stock_quantity) VALUES
(6, 'iPhone 15 Pro', 'Latest Apple smartphone with advanced features', 999.99, 'IPHONE15PRO', 50),
(7, 'MacBook Air M2', 'Lightweight laptop with M2 chip', 1199.99, 'MACBOOKAIRM2', 25),
(8, 'Men\'s Cotton T-Shirt', 'Comfortable cotton t-shirt', 29.99, 'MENS-TSHIRT-001', 100),
(9, 'Women\'s Summer Dress', 'Elegant summer dress', 79.99, 'WOMENS-DRESS-001', 75);

-- =====================================================
-- VIEWS FOR COMMON QUERIES
-- =====================================================

-- View for product catalog with category information
CREATE VIEW product_catalog AS
SELECT 
    p.product_id,
    p.product_name,
    p.description,
    p.price,
    p.stock_quantity,
    c.category_name,
    p.is_active,
    p.featured
FROM products p
JOIN categories c ON p.category_id = c.category_id
WHERE p.is_active = TRUE;

-- View for order summary
CREATE VIEW order_summary AS
SELECT 
    o.order_id,
    o.order_number,
    u.username,
    u.email,
    o.order_status,
    o.total_amount,
    o.order_date,
    COUNT(oi.order_item_id) as item_count
FROM orders o
JOIN users u ON o.user_id = u.user_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id;

-- =====================================================
-- DATABASE SCHEMA SUMMARY
-- =====================================================
/*
RELATIONSHIPS IMPLEMENTED:

1. ONE-TO-MANY RELATIONSHIPS:
   - users → addresses (One user can have multiple addresses)
   - users → orders (One user can have multiple orders)
   - users → payment_methods (One user can have multiple payment methods)
   - users → shopping_cart (One user can have multiple cart items)
   - categories → products (One category can have multiple products)
   - categories → categories (Self-referencing for subcategories)
   - orders → order_items (One order can have multiple items)
   - products → product_images (One product can have multiple images)

2. MANY-TO-MANY RELATIONSHIPS:
   - users ↔ products (through shopping_cart table)
   - users ↔ products (through reviews table)
   - orders ↔ products (through order_items table)

3. CONSTRAINTS IMPLEMENTED:
   - PRIMARY KEY: All tables have auto-incrementing primary keys
   - FOREIGN KEY: All relationships properly constrained with CASCADE/RESTRICT
   - NOT NULL: Critical fields marked as required
   - UNIQUE: Email, username, SKU, order_number uniqueness enforced
   - CHECK: Data validation for prices, ratings, quantities, etc.
   - ENUM: Controlled vocabularies for status fields

4. BUSINESS RULES ENFORCED:
   - Stock management through triggers
   - Price calculations automated
   - Default address management
   - Referential integrity maintained
   - Data validation at database level

This schema supports a full-featured e-commerce platform with proper
normalization, data integrity, and performance optimization.
*/
