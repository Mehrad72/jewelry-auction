/**
 * Local-only seeding that needs the Auth and Storage APIs (runs after `supabase db reset`):
 *  - creates admin@example.test and buyer@example.test (password Password123!)
 *  - generates 2 placeholder photos per seeded item and uploads them to item-photos
 * Uses the service-role key from .env.local. Never run against production.
 */
import { createClient } from "@supabase/supabase-js";
import { config } from "dotenv";
import sharp from "sharp";

config({ path: ".env.local" });

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!url || !serviceKey) throw new Error("Missing NEXT_PUBLIC_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env.local");
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(url)) {
  throw new Error(`Refusing to seed a non-local Supabase (${url}).`);
}

const supabase = createClient(url, serviceKey, { auth: { persistSession: false } });

const PASSWORD = "Password123!";
const NO_PHOTO_TITLE = "No Photo Test Pendant";

async function createUsers() {
  const users = [
    { email: "admin@example.test", fullName: "Demo Admin", admin: true },
    { email: "buyer@example.test", fullName: "Demo Buyer", admin: false },
  ];
  for (const u of users) {
    const { data, error } = await supabase.auth.admin.createUser({
      email: u.email,
      password: PASSWORD,
      email_confirm: true,
      user_metadata: { full_name: u.fullName },
    });
    if (error) throw new Error(`createUser ${u.email}: ${error.message}`);
    if (u.admin) {
      const { error: roleError } = await supabase.from("profiles").update({ role: "admin" }).eq("id", data.user.id);
      if (roleError) throw new Error(`promote ${u.email}: ${roleError.message}`);
    }
    console.log(`user ${u.email}${u.admin ? " (admin)" : ""}`);
  }
}

const escapeXml = (s: string) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

function shapeFor(itemType: string): string {
  const gold = 'fill="none" stroke="#b8893a" stroke-width="18"';
  switch (itemType) {
    case "Ring":
      return `<circle cx="400" cy="330" r="150" ${gold}/>`;
    case "Earrings":
      return `<circle cx="290" cy="330" r="90" ${gold}/><circle cx="510" cy="330" r="90" ${gold}/>`;
    case "Pendant":
    case "Brooch":
      return `<path d="M250 180 Q400 520 550 180" ${gold}/><circle cx="400" cy="410" r="40" ${gold}/>`;
    default: // Chain, Bracelet, Bangle
      return `<ellipse cx="400" cy="330" rx="250" ry="130" ${gold}/>`;
  }
}

async function placeholderPng(title: string, itemType: string, position: number): Promise<Buffer> {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="800" height="800">
    <rect width="800" height="800" fill="#f8ead0"/>
    ${shapeFor(itemType)}
    <text x="400" y="620" font-family="Arial, sans-serif" font-size="36" fill="#1b2438" text-anchor="middle">${escapeXml(title)}</text>
    <text x="400" y="680" font-family="Arial, sans-serif" font-size="28" fill="#6b7280" text-anchor="middle">Sample photo ${position + 1} of 2</text>
  </svg>`;
  return sharp(Buffer.from(svg)).png().toBuffer();
}

async function uploadPhotos() {
  const { data: items, error } = await supabase.from("items").select("id, title, item_type").order("id");
  if (error) throw new Error(`load items: ${error.message}`);

  let count = 0;
  for (const item of items) {
    if (item.title === NO_PHOTO_TITLE) continue;
    for (const position of [0, 1]) {
      const path = `items/${item.id}/${position}.png`;
      const png = await placeholderPng(item.title, item.item_type, position);
      const { error: upErr } = await supabase.storage
        .from("item-photos")
        .upload(path, png, { contentType: "image/png", upsert: true });
      if (upErr) throw new Error(`upload ${path}: ${upErr.message}`);
      const { error: rowErr } = await supabase
        .from("item_photos")
        .upsert({ item_id: item.id, storage_path: path, position }, { onConflict: "item_id,position" });
      if (rowErr) throw new Error(`item_photos ${path}: ${rowErr.message}`);
      count++;
    }
  }
  console.log(`photos uploaded: ${count}`);
}

async function main() {
  await createUsers();
  await uploadPhotos();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
