"""
Wraps every standalone Supabase write block in a try/catch
so a DB write failure never crashes the Edge Function response.
"""
import re

path = r'C:\Users\sayed\Downloads\Digital Chit Fund App (6)\supabase\functions\server\index.tsx'

with open(path, encoding='utf-8') as f:
    content = f.read()

# Replace every:
#   // ── Write to Supabase `X` table ──
#   await supabase.from("X")...
# with the same thing wrapped in try { } catch(dbErr) { ... }
# only if NOT already inside a try block

pattern = re.compile(
    r'([ \t]+)(// ── Write to Supabase [^\n]+\n'
    r'(?:[ \t]+(?:// [^\n]*)?\n)*'          # optional sub-comments
    r'[ \t]+await supabase[\s\S]+?\.select\(\);)\n',
    re.MULTILINE
)

def wrap_match(m):
    indent = m.group(1)
    block  = m.group(2)
    # already wrapped?
    return f"{indent}try {{\n{block}\n{indent}}} catch(dbWErr) {{ console.log('Supabase write (non-fatal):', dbWErr); }}\n"

# Check how many matches
matches = list(pattern.finditer(content))
print(f"Found {len(matches)} write blocks to wrap")

new_content = pattern.sub(wrap_match, content)

# Verify brace balance
open_b  = new_content.count('{')
close_b = new_content.count('}')
print(f"Braces: {open_b} open, {close_b} close, diff={open_b-close_b}")

if open_b == close_b:
    with open(path, 'w', encoding='utf-8') as f:
        f.write(new_content)
    print("File saved successfully")
else:
    print("WARNING: brace mismatch - file NOT saved")
    # Save original
    print("Original file preserved")
