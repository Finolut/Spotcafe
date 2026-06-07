-- ============================================================
-- SpotCafe - Supabase SQL Setup
-- Jalankan di: Supabase Dashboard > SQL Editor
-- ============================================================

-- 1. TABEL CATEGORIES
create table if not exists categories (
  id   serial primary key,
  name text not null,
  icon text not null  -- nama emoji / icon
);

-- 2. TABEL CAFES (utama)
create table if not exists cafes (
  id          serial primary key,
  category_id integer references categories(id),
  name        text    not null,
  address     text    not null,
  description text,
  lat         double precision not null,
  lng         double precision not null,
  open_hours  text,
  photo_url   text,
  photos      text[]  default '{}',   -- array URL foto tambahan (galeri)
  rating      numeric(2,1) default 4.0,
  kecamatan   text,
  price_start integer,
  price_end   integer,
  phone       text,
  created_at  timestamptz default now()
);

-- 3. INDEX koordinat supaya query cepat
create index if not exists cafes_latlng_idx on cafes (lat, lng);
create index if not exists cafes_category_idx on cafes (category_id);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table categories enable row level security;
alter table cafes enable row level security;

-- Siapa saja bisa READ (publik)
create policy "public read categories"
  on categories for select using (true);

create policy "public read cafes"
  on cafes for select using (true);

-- ============================================================
-- SEED DATA - CATEGORIES
-- ============================================================
insert into categories (id, name, icon) values
  (1,  'Rustic & Industrial', '🪵'),
  (2,  'Tropical & Aesthetic', '🌴'),
  (3,  'Heritage & Vintage',   '🏛️'),
  (4,  'Specialty Coffee',     '☕'),
  (5,  'Bistro & Modern',      '🍽️'),
  (6,  'Garden & Greenery',    '🌿'),
  (7,  'Bakery & Pastry',      '🥐'),
  (8,  'Rooftop & View',       '🌆'),
  (9,  'WFC Friendly',         '💻'),
  (10, 'Mall & Grab-and-go',   '🛍️')
on conflict (id) do nothing;

-- ============================================================
-- SEED DATA - 25 CAFES SURABAYA
-- ============================================================
insert into cafes (category_id, name, address, description, lat, lng, open_hours, rating, kecamatan, price_start, price_end, phone, photo_url, photos) values

(1,  'TBRK Rumah Kopi',
     'Jl. Ngagel Jaya Utara No. 15',
     'Cafe dengan konsep rustic industrial yang kental dengan unsur kayu dan rotan.',
     -7.2831, 112.7589, '10:00 - 22:00', 4.5, 'Gubeng', 20000, 45000, '08123456701',
     'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1554118811-1e0d58224f24?q=80&w=600&auto=format&fit=crop']),

(2,  'Tropikal Coffee',
     'Jl. Keputih Timur Jaya No. 20',
     'Mengusung tema musim panas ala Bali dengan warna pink ikonik.',
     -7.2941, 112.7965, '09:00 - 22:00', 4.3, 'Sukolilo', 25000, 50000, '08123456702',
     'https://images.unsplash.com/photo-1554118811-1e0d58224f24?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1554118811-1e0d58224f24?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?q=80&w=600&auto=format&fit=crop']),

(3,  'Locaāhands',
     'Jl. Opak No. 39',
     'Bangunan bergaya kolonial dengan menu artisan dan suasana fine dining yang santai.',
     -7.2865, 112.7358, '07:00 - 22:00', 4.6, 'Tegalsari', 35000, 80000, '08123456703',
     'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1507133750040-4a8f57021571?q=80&w=600&auto=format&fit=crop']),

(1,  'Rustic Market',
     'Graha Natura, Lontar',
     'Menawarkan suasana pedesaan Eropa dengan padang rumput luas dan bangunan kayu.',
     -7.2798, 112.6582, '10:00 - 21:00', 4.4, 'Sambikerep', 30000, 75000, '08123456704',
     'https://images.unsplash.com/photo-1507133750040-4a8f57021571?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1507133750040-4a8f57021571?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1445116572660-236099ec97a0?q=80&w=600&auto=format&fit=crop']),

(3,  'Kopi Toko Djawa',
     'Jl. Tunjungan No. 64',
     'Cabang dari Bandung, menempati gedung tua di kawasan bersejarah Tunjungan.',
     -7.2581, 112.7386, '08:00 - 22:00', 4.7, 'Genteng', 18000, 40000, '08123456705',
     'https://images.unsplash.com/photo-1445116572660-236099ec97a0?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1445116572660-236099ec97a0?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1521017432531-fbd92d768814?q=80&w=600&auto=format&fit=crop']),

(4,  'Expat. Roasters',
     'Jl. Dharmahusada Indah No. 188',
     'Spesialis kopi asal Bali dengan desain interior futuristik dan minimalis.',
     -7.2690, 112.7801, '07:00 - 21:00', 4.5, 'Mulyorejo', 30000, 65000, '08123456706',
     'https://images.unsplash.com/photo-1521017432531-fbd92d768814?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1521017432531-fbd92d768814?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1498804103079-a6351b050096?q=80&w=600&auto=format&fit=crop']),

(3,  'Carpentier Kitchen',
     'Jl. Untung Suropati No. 83',
     'Cafe yang menyatu dengan toko pakaian (distro) dengan gaya vintage rumahan.',
     -7.2745, 112.7412, '09:00 - 21:00', 4.2, 'Tegalsari', 25000, 60000, '08123456707',
     'https://images.unsplash.com/photo-1498804103079-a6351b050096?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1498804103079-a6351b050096?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?q=80&w=600&auto=format&fit=crop']),

(4,  'Monopole Coffee Lab',
     'Jl. Boulevard Famili Utara',
     'Fokus pada kualitas biji kopi dengan desain modern minimalis yang tenang.',
     -7.2861, 112.6823, '08:00 - 22:00', 4.6, 'Dukuh Pakis', 28000, 70000, '08123456708',
     'https://images.unsplash.com/photo-1509042239860-f550ce710b93?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1509042239860-f550ce710b93?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1511920170033-f8396924c348?q=80&w=600&auto=format&fit=crop']),

(1,  'Volks Coffee',
     'Jl. Thamrin No. 34',
     'Desain industrial monokrom yang sangat populer bagi pecinta gaya minimalis.',
     -7.2715, 112.7367, '08:00 - 20:00', 4.3, 'Tegalsari', 25000, 55000, '08123456709',
     'https://images.unsplash.com/photo-1511920170033-f8396924c348?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1511920170033-f8396924c348?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1461023258079-35b91b768b36?q=80&w=600&auto=format&fit=crop']),

(5,  'Jokopi (Dinoyo)',
     'Jl. Dinoyo No. 83B',
     'Tempat nongkrong favorit anak muda dengan harga terjangkau dan buka hingga larut.',
     -7.2845, 112.7432, '07:00 - 00:00', 4.4, 'Tegalsari', 15000, 35000, '08123456710',
     'https://images.unsplash.com/photo-1461023258079-35b91b768b36?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1461023258079-35b91b768b36?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1508215885820-4585e56135c8?q=80&w=600&auto=format&fit=crop']),

(5,  'Common Grounds',
     'Galaxy Mall 2, Lt. Ground',
     'Cafe modern dengan menu brunch yang lengkap dan kopi berkualitas tinggi.',
     -7.2758, 112.7794, '10:00 - 22:00', 4.5, 'Mulyorejo', 35000, 90000, '08123456711',
     'https://images.unsplash.com/photo-1508215885820-4585e56135c8?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1508215885820-4585e56135c8?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?q=80&w=600&auto=format&fit=crop']),

(5,  'Historica Coffee',
     'Jl. Sumatra No. 40',
     'Salah satu pionir cafe estetik di Surabaya dengan nuansa klasik modern.',
     -7.2712, 112.7478, '09:00 - 22:00', 4.6, 'Gubeng', 25000, 65000, '08123456712',
     'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop']),

(1,  'BlackBarn Coffee',
     'Jl. Untung Suropati No. 79',
     'Memanfaatkan bangunan lama dengan interior industrial yang hangat dan cozy.',
     -7.2748, 112.7415, '09:00 - 22:30', 4.4, 'Tegalsari', 20000, 50000, '08123456713',
     'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1559925393-8be0ec4767c8?q=80&w=600&auto=format&fit=crop']),

(7,  'Cali Pastry',
     'Jl. Darmo Permai Timur',
     'Terkenal dengan berbagai macam pilihan pastry dan suasana ala California.',
     -7.2792, 112.6905, '07:00 - 21:00', 4.3, 'Dukuh Pakis', 25000, 60000, '08123456714',
     'https://images.unsplash.com/photo-1559925393-8be0ec4767c8?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1559925393-8be0ec4767c8?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1485182708500-e8f1f318ba72?q=80&w=600&auto=format&fit=crop']),

(3,  'Grandfather Coffee',
     'Jl. Kalasan No. 25',
     'Cafe dengan nuansa barang antik dan suasana seperti di rumah kakek sendiri.',
     -7.2612, 112.7567, '12:00 - 22:00', 4.5, 'Tambaksari', 15000, 45000, '08123456715',
     'https://images.unsplash.com/photo-1485182708500-e8f1f318ba72?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1485182708500-e8f1f318ba72?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1525648199074-cee30ba79a4a?q=80&w=600&auto=format&fit=crop']),

(6,  'Noach Cafe & Bistro',
     'Jl. Pregolan No. 4',
     'Interior yang elegan dengan banyak tanaman hijau di dalam ruangan.',
     -7.2655, 112.7408, '10:00 - 22:00', 4.4, 'Tegalsari', 30000, 85000, '08123456716',
     'https://images.unsplash.com/photo-1525648199074-cee30ba79a4a?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1525648199074-cee30ba79a4a?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1534040385190-7fee68f0c2b5?q=80&w=600&auto=format&fit=crop']),

(6,  'Thunbergia Coffee',
     'Jl. Manyar Kertoarjo',
     'Hidden gem dengan banyak tanaman rambat dan suasana yang asri.',
     -7.2789, 112.7688, '08:00 - 22:00', 4.7, 'Mulyorejo', 22000, 50000, '08123456717',
     'https://images.unsplash.com/photo-1534040385190-7fee68f0c2b5?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1534040385190-7fee68f0c2b5?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1517433456452-f9633a875f6f?q=80&w=600&auto=format&fit=crop']),

(9,  'Double Shot',
     'Jl. Mayjen Jonosewojo',
     'Cafe minimalis modern yang cocok untuk kerja (Work From Cafe).',
     -7.2877, 112.6789, '07:00 - 21:00', 4.3, 'Wiyung', 20000, 45000, '08123456718',
     'https://images.unsplash.com/photo-1517433456452-f9633a875f6f?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1517433456452-f9633a875f6f?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1509440159596-0249088772ff?q=80&w=600&auto=format&fit=crop']),

(5,  'Seis Cafe & Bistro',
     'Jl. Dr. Soetomo No. 69',
     'Menawarkan menu makanan berat dan kopi dengan desain interior kontemporer.',
     -7.2721, 112.7345, '10:00 - 22:00', 4.2, 'Tegalsari', 25000, 70000, '08123456719',
     'https://images.unsplash.com/photo-1509440159596-0249088772ff?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1509440159596-0249088772ff?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?q=80&w=600&auto=format&fit=crop']),

(7,  'Gatherinc Bistro',
     'Jl. Taman Gapura, G-25',
     'Terkenal dengan hidangan penutup (dessert) dan menu sarapan internasional.',
     -7.2854, 112.6455, '09:00 - 21:00', 4.5, 'Sambikerep', 35000, 95000, '08123456720',
     'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1549931319-a545dcf3bc73?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1551887196-72e32aff7af0?q=80&w=600&auto=format&fit=crop']),

(5,  'One of A Kind',
     'Jl. Mayjen Yono Suwoyo',
     'Cafe artistik dengan dekorasi yang unik dan berbeda di setiap sudutnya.',
     -7.2912, 112.6754, '10:00 - 22:00', 4.4, 'Wiyung', 25000, 60000, '08123456721',
     'https://images.unsplash.com/photo-1551887196-72e32aff7af0?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1551887196-72e32aff7af0?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?q=80&w=600&auto=format&fit=crop']),

(7,  'Communal Coffee',
     'Jl. Kertajaya Indah Middle',
     'Ruang komunal yang luas, cocok untuk kumpul komunitas atau rapat.',
     -7.2765, 112.7854, '08:00 - 22:00', 4.3, 'Mulyorejo', 20000, 55000, '08123456722',
     'https://images.unsplash.com/photo-1504674900247-0877df9cc836?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1504674900247-0877df9cc836?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?q=80&w=600&auto=format&fit=crop']),

(7,  'Drunk Baker',
     'Jl. Raya Darmo Permai I',
     'Fokus pada sajian roti dan kopi dalam ruangan yang minimalis estetik.',
     -7.2755, 112.6922, '07:00 - 21:00', 4.4, 'Dukuh Pakis', 18000, 45000, '08123456723',
     'https://images.unsplash.com/photo-1578985545062-69928b1d9587?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1578985545062-69928b1d9587?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?q=80&w=600&auto=format&fit=crop']),

(8,  'Belly Buddy',
     'Rooftop, Jl. Raya Ngagel',
     'Cafe rooftop dengan pemandangan kota dan suasana yang santai di sore hari.',
     -7.2889, 112.7501, '16:00 - 23:00', 4.6, 'Wonokromo', 20000, 65000, '08123456724',
     'https://images.unsplash.com/photo-1522071820081-009f0129c71c?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1522071820081-009f0129c71c?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop']),

(10, 'Titik Koma (Pakuwon)',
     'Pakuwon Mall, Lt. 2',
     'Coffee shop lokal yang fokus pada efisiensi dan kualitas kopi yang konsisten.',
     -7.2891, 112.6759, '10:00 - 22:00', 4.2, 'Wiyung', 18000, 40000, '08123456725',
     'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop',
     array['https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?q=80&w=600&auto=format&fit=crop', 'https://images.unsplash.com/photo-1554118811-1e0d58224f24?q=80&w=600&auto=format&fit=crop']);

-- ============================================================
-- MIGRATION: Tambah kolom baru ke tabel yang sudah ada
-- ============================================================
alter table cafes
  add column if not exists photos text[] default '{}',
  add column if not exists kecamatan text,
  add column if not exists price_start integer,
  add column if not exists price_end integer,
  add column if not exists phone text;

-- ============================================================
-- RLS: Izinkan admin INSERT / UPDATE / DELETE cafes
-- (Ganti 'admin' sesuai role yang kamu set di Supabase)
-- ============================================================

-- Admin bisa insert cafe baru
create policy if not exists "admin insert cafes"
  on cafes for insert
  with check (
    (select raw_user_meta_data->>'role'
     from auth.users
     where id = auth.uid()) = 'admin'
  );

-- Admin bisa update cafe
create policy if not exists "admin update cafes"
  on cafes for update
  using (
    (select raw_user_meta_data->>'role'
     from auth.users
     where id = auth.uid()) = 'admin'
  );

-- Admin bisa delete cafe
create policy if not exists "admin delete cafes"
  on cafes for delete
  using (
    (select raw_user_meta_data->>'role'
     from auth.users
     where id = auth.uid()) = 'admin'
  );
