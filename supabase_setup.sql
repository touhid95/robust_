-- =============================================
-- ROBUST ACADEMIA — Supabase Database Setup
-- Run this in: Supabase Dashboard → SQL Editor
-- =============================================

-- 1. User profiles table (extends Supabase auth.users)
CREATE TABLE public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  name TEXT,
  role TEXT DEFAULT 'student' CHECK (role IN ('student', 'writer', 'admin')),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-create profile when a user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, role)
  VALUES (
    NEW.id,
    NEW.raw_user_meta_data->>'name',
    COALESCE(NEW.raw_user_meta_data->>'role', 'student')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 2. Orders table
CREATE TABLE public.orders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('essay','assignment','dissertation','research','coursework','case-study','thesis','programming')),
  subject TEXT NOT NULL,
  deadline TIMESTAMPTZ NOT NULL,
  pages_words INTEGER NOT NULL,
  instructions TEXT,
  citation_style TEXT DEFAULT 'apa' CHECK (citation_style IN ('apa','harvard','mla','chicago','ieee','other','none')),
  academic_level TEXT DEFAULT 'undergraduate' CHECK (academic_level IN ('highschool','undergraduate','masters','phd')),
  status TEXT DEFAULT 'pending_payment' CHECK (status IN ('pending_payment','in_progress','completed','revision','cancelled')),
  price NUMERIC NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  writer_id UUID REFERENCES public.profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Row Level Security (RLS) — important for security!
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Profiles: users can read their own profile
CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

-- Orders: students see only their own orders
CREATE POLICY "Students view own orders" ON public.orders
  FOR SELECT USING (auth.uid() = user_id);

-- Orders: admins see all orders (set role in metadata)
CREATE POLICY "Admins view all orders" ON public.orders
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Orders: students can create orders
CREATE POLICY "Students can create orders" ON public.orders
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Orders: admins can update any order
CREATE POLICY "Admins can update orders" ON public.orders
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'writer')
    )
  );

-- =============================================
-- 4. Admin Content Tables (public read, admin write)
-- =============================================

-- Services
CREATE TABLE public.admin_services (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  description TEXT,
  start_price NUMERIC DEFAULT 15,
  features TEXT[],
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- FAQs
CREATE TABLE public.admin_faqs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  question TEXT NOT NULL,
  answer TEXT NOT NULL,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Testimonials
CREATE TABLE public.admin_testimonials (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  university TEXT,
  subject TEXT,
  quote TEXT NOT NULL,
  rating INTEGER DEFAULT 5 CHECK (rating BETWEEN 1 AND 5),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Public can read all content tables
ALTER TABLE public.admin_services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_faqs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_testimonials ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read services" ON public.admin_services FOR SELECT USING (true);
CREATE POLICY "Public read faqs" ON public.admin_faqs FOR SELECT USING (true);
CREATE POLICY "Public read testimonials" ON public.admin_testimonials FOR SELECT USING (true);

-- Only admins can write to content tables
CREATE POLICY "Admin write services" ON public.admin_services FOR ALL USING (
  EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
);
CREATE POLICY "Admin write faqs" ON public.admin_faqs FOR ALL USING (
  EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
);
CREATE POLICY "Admin write testimonials" ON public.admin_testimonials FOR ALL USING (
  EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
);
