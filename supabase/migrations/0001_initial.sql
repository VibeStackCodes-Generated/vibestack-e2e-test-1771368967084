CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE IF NOT EXISTS user_profile (
  id UUID DEFAULT auth.uid() PRIMARY KEY UNIQUE,
  display_name TEXT,
  avatar_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE user_profile ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON user_profile FOR SELECT TO authenticated USING (id = (select auth.uid()));

CREATE POLICY "Users can insert own profile" ON user_profile FOR INSERT TO authenticated WITH CHECK (id = (select auth.uid()));

CREATE POLICY "Users can update own profile" ON user_profile FOR UPDATE TO authenticated USING (id = (select auth.uid())) WITH CHECK (id = (select auth.uid()));

CREATE POLICY "Users can delete own profile" ON user_profile FOR DELETE TO authenticated USING (id = (select auth.uid()));

CREATE TRIGGER trg_user_profile_updated_at BEFORE UPDATE ON user_profile FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS bookmark (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES user_profile(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  description TEXT,
  is_starred BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE bookmark ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own bookmarks" ON bookmark FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Users can insert own bookmarks" ON bookmark FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can update own bookmarks" ON bookmark FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can delete own bookmarks" ON bookmark FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE INDEX idx_bookmark_user_id ON bookmark (user_id);

CREATE TRIGGER trg_bookmark_updated_at BEFORE UPDATE ON bookmark FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS tag (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES user_profile(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE tag ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own tags" ON tag FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Users can insert own tags" ON tag FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can update own tags" ON tag FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can delete own tags" ON tag FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE INDEX idx_tag_user_id ON tag (user_id);

CREATE TRIGGER trg_tag_updated_at BEFORE UPDATE ON tag FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS bookmark_tag (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  bookmark_id UUID NOT NULL REFERENCES bookmark(id) ON DELETE CASCADE,
  tag_id UUID NOT NULL REFERENCES tag(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE bookmark_tag ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own bookmark tags" ON bookmark_tag FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM bookmark b WHERE b.id = bookmark_id AND b.user_id = (select auth.uid())));

CREATE POLICY "Users can insert own bookmark tags" ON bookmark_tag FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM bookmark b WHERE b.id = bookmark_id AND b.user_id = (select auth.uid())));

CREATE POLICY "Users can delete own bookmark tags" ON bookmark_tag FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM bookmark b WHERE b.id = bookmark_id AND b.user_id = (select auth.uid())));

CREATE INDEX idx_bookmark_tag_bookmark_id ON bookmark_tag (bookmark_id);

CREATE INDEX idx_bookmark_tag_tag_id ON bookmark_tag (tag_id);

CREATE TRIGGER trg_bookmark_tag_updated_at BEFORE UPDATE ON bookmark_tag FOR EACH ROW EXECUTE FUNCTION update_updated_at();