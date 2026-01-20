create table post (
	post_id serial primary key,
	user_id int not null,
	content text,
	tags text[],
	created_at timestamp default current_timestamp,
	is_public boolean default true
);

create table post_like (
	user_id int not null,
	post_id int not null,
	liked_at timestamp default current_timestamp,
	primary key(user_id, post_id)
);

insert into post (user_id, content, tags, created_at, is_public) values
(1, 'du lịch đà lạt rất đẹp', array['travel', 'vietnam'], now() - interval '1 day', true),
(2, 'kinh nghiệm du lịch nhật bản', array['travel', 'japan'], now() - interval '3 days', true),
(3, 'ẩm thực sài gòn', array['food'], now() - interval '10 days', true),
(1, 'du lịch châu âu tự túc', array['travel', 'europe'], now() - interval '5 days', true),
(4, 'học sql cơ bản', array['database'], now() - interval '2 days', false),
(2, 'du lịch biển nha trang', array['travel', 'sea'], now() - interval '6 days', true),
(3, 'review khách sạn giá rẻ', array['travel', 'review'], now() - interval '20 days', true),
(5, 'du lịch phượt tây bắc', array['travel', 'mountain'], now() - interval '4 days', true);

insert into post_like (user_id, post_id) values
(1, 1),
(2, 1),
(3, 2),
(1, 4),
(5, 6);

-- Tối ưu hóa truy vấn tìm kiếm bài đăng công khai theo từ khóa
-- Truy vấn gốc
explain analyze
select * from post
where is_public = true and content ilike '%du lịch%';
-- "Execution Time: 0.416 ms"
-- Tạo index
create index idx_post_lower_content on post (lower(content))
where is_public = true;
-- Truy vấn sau khi tối ưu
explain analyze
select * from post
where is_public = true and content ilike '%du lịch%';
-- "Execution Time: 0.086 ms"

-- Tối ưu hóa truy vấn lọc bài đăng theo thẻ (tags)
-- Truy vấn gốc
explain analyze
select * from post
where tags @> array['travel'];
-- Execution Time: 0.177 ms
-- Tạo index
create index idx_post_gin_tags on post using gin(tags);
-- Truy vấn sau khi tối ưu
explain analyze
select * from post
where tags @> array['travel'];
-- Execution Time: 0.062 ms

-- Tối ưu hóa truy vấn tìm bài đăng mới trong 7 ngày gần nhất
-- Tạo Partial Index cho bài viết công khai gần đây
create index idx_post_recent_public
on post(created_at desc)
where is_public = true;
-- Kiểm tra hiệu suất với truy vấn
explain analyze
select * from post
where is_public = true and created_at >= now() - interval '7 days';
-- Execution Time: 0.087 ms

-- Phân tích chỉ mục tổng hợp (Composite Index)
-- Tạo chỉ mục (user_id, created_at DESC)
create index idx_post_user_id_created_at
on post(user_id, created_at desc);
-- Kiểm tra hiệu suất khi người dùng xem “bài đăng gần đây của bạn bè”
explain analyze
select * from post
where user_id = 1
order by created_at desc
limit 5;
-- Execution Time: 0.077 ms