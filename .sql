-- 1. Khởi tạo các Type Enum để chuẩn hóa dữ liệu trạng thái
CREATE TYPE website_status AS ENUM ('active', 'inactive', 'pending_deployment', 'maintenance');
CREATE TYPE project_environment AS ENUM ('production', 'staging', 'development');

-- 2. Tạo bảng quản lý danh sách website/dự án
CREATE TABLE sys_projects (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    url VARCHAR(255) NOT NULL UNIQUE,
    status website_status DEFAULT 'pending_deployment'::website_status,
    environment project_environment DEFAULT 'production'::project_environment,
    repository_url VARCHAR(255),
    last_ping_code INT, -- Lưu HTTP Status Code gần nhất (ví dụ: 200, 404, 500)
    last_checked_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. Tạo function tự động cập nhật trường updated_at
CREATE OR REPLACE FUNCTION update_modified_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = timezone('utc'::text, now());
    RETURN NEW;
END;
$$ language 'plpgsql';

-- 4. Tạo trigger áp dụng function trên cho bảng sys_projects
CREATE TRIGGER update_sys_projects_modtime
    BEFORE UPDATE ON sys_projects
    FOR EACH ROW
    EXECUTE PROCEDURE update_modified_column();

-- Bật tính năng mã hóa bảo mật cấp dòng
ALTER TABLE sys_projects ENABLE ROW LEVEL SECURITY;

-- Tạo Policy: Chỉ cho phép User đã qua Authenticate được Read/Write dữ liệu dự án
CREATE POLICY "Allow full access to authenticated admins only" 
ON sys_projects 
FOR ALL 
TO authenticated 
USING (true) 
WITH CHECK (true);