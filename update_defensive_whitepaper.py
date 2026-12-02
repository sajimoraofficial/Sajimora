"""Create a code-aligned local revision while preserving the prior site files."""
from pathlib import Path
import hashlib
import json
import shutil

site = Path(__file__).resolve().parent
archive = site / 'whitepaper-archive'
archive.mkdir(exist_ok=True)
for name in ('whitepaper.html', 'Sajimora_Technical_Whitepaper.pdf', 'publication-manifest.json', 'publication-manifest.txt'):
    dest = archive / name
    if not dest.exists():
        shutil.copy2(site / name, dest)

old = (archive / 'whitepaper.html').read_text(encoding='utf-8')
head = old.split('  <!-- Main Content Container -->', 1)[0]
head = head.replace('href="Sajimora_Technical_Whitepaper.pdf" download', 'href="whitepaper-archive/Sajimora_Technical_Whitepaper.pdf" download')
head = head.replace('<span>Download PDF</span>', '<span>Historical v1.1 PDF</span>')
body = '''  <main class="max-w-5xl mx-auto px-6 py-12">
    <div class="border-b border-white/[0.08] pb-10 mb-12">
      <div class="inline-flex px-3 py-1 rounded-full text-xs font-mono bg-indigo-500/10 border border-indigo-500/30 text-indigo-400 mb-6">Technical disclosure · revision 1.2</div>
      <h1 class="text-3xl md:text-5xl font-extrabold tracking-tight text-white mb-6 leading-tight">Sajimora&trade;: Evidence-Grounded Static Analysis and Contract Verification</h1>
      <p class="text-lg text-slate-400 max-w-3xl leading-relaxed mb-6">A technical record of source analysis, bounded shape synthesis, and repository evidence.</p>
      <div class="text-xs font-mono text-slate-400 space-y-2">
        <p>Author: The Sajimora&trade; Architecture &amp; Research Group · Contact: <a class="text-indigo-400 underline" href="mailto:admin@sajimora.com">admin@sajimora.com</a></p>
        <p>Revision prepared: 29 November 2026. Public availability of this revision begins when it is actually published; this date does not establish publication.</p>
        <p><a class="text-indigo-400 underline" href="whitepaper-archive/whitepaper.html">Earlier v1.1 HTML snapshot</a> · <a class="text-indigo-400 underline" href="whitepaper-archive/Sajimora_Technical_Whitepaper.pdf">Earlier v1.1 PDF snapshot</a> · <a class="text-indigo-400 underline" href="publication-manifest.json">Revision manifest</a></p>
      </div>
    </div>
    <article class="space-y-10 text-slate-300 leading-relaxed text-sm">
      <section class="bg-amber-950/20 border border-amber-500/40 rounded-2xl p-6">
        <h2 class="text-amber-300 font-bold mb-2">Purpose and scope</h2>
        <p>This document records the technical subject matter described below for consideration as potential prior art when publicly accessible. Its effect depends on actual public accessibility, dates, the specific disclosure, the claims at issue and applicable law. It does not establish a patent, guarantee freedom to operate, or invalidate any patent. Public disclosure can also affect the publisher's own future patent options.</p>
        <p class="mt-3">This revision describes selected code-checked implementation mechanisms and their limitations. The earlier snapshot is retained as a historical artifact; its embedded date is an assertion, not independent evidence of public availability. Its benchmark and proposed architecture claims have not been independently revalidated for this revision.</p>
      </section>
      <section><h2 class="text-2xl font-bold text-white mb-4">1. Problem and approach</h2>
        <p>Source-level contract analysis seeks evidence about provider endpoints, client uses, and the data shapes exchanged between them. Text search can locate spelling matches but does not by itself establish type, serialization or call relationships. Sajimora combines syntax-based extraction, representations of wire contracts and evidence-aware comparison. Analysis is bounded and can report unresolved or incomplete evidence; supported languages and constructs vary by component.</p>
      </section>
      <section><h2 class="text-2xl font-bold text-white mb-4">2. Sharded syntax-tree cache</h2>
        <p>One implementation initializes a shared cache with 64 independently locked maps. A key contains the grammar and a 64-bit DefaultHasher result computed from the grammar, source length and source bytes. The hash modulo 64 selects a shard. A worker acquires a read lock and returns a cloned cached tree on a hit. On a miss, it reuses or creates a Tree-sitter parser in thread-local storage keyed by grammar, parses the source, and takes that shard's write lock to insert a clone if the shard contains fewer than 4096 entries.</p>
        <p class="mt-3">Different shards can be accessed without one common cache lock; operations on the same shard can block. Concurrent misses may parse the same input, and a hash collision is not a source equality check. Clearing the cache takes shard write locks in turn. The implementation does not claim cryptographic hashing, non-blocking execution, or a measured speedup.</p>
      </section>
      <section><h2 class="text-2xl font-bold text-white mb-4">3. Bounded structural shape synthesis</h2>
        <p>A language-independent semantic representation includes literals, objects, arrays, identifiers, branches and unknown nodes, among others. A TypeScript syntax adapter converts supported nodes to this representation. A resolver walks supported expressions and known local bindings to produce a <code>WireType</code> candidate with source evidence. In one example, an object with string and boolean literal properties yields corresponding object properties and evidence; an identifier with no matching local binding yields an unknown type.</p>
        <p class="mt-3">The implementation's configurable default budget is 256 visited nodes, nesting depth 3, two binding hops and one helper hop. A budget field does not imply full support for the corresponding operation: unsupported calls can resolve to unknown. An empty array yields an unknown element type, while the illustrated resolver uses its first element as evidence for a nonempty array. Supported branch merging can mark a property optional when it appears in only one branch. The candidate is created in shadow status and is not automatically an authoritative verdict; nested unknown values require attention even when container metadata says complete.</p>
      </section>
      <section><h2 class="text-2xl font-bold text-white mb-4">4. Repository evidence and limitations</h2>
        <p>An offline SQLite index stores file information, syntax facts and relationship observations. SHA-256 content fingerprints and separate analyzer input fingerprints support incremental refresh. Query results can include source spans, candidate symbols and candidate relationships. Calls and imports can remain unresolved and inferred edges are not proof of semantic relationships. A consumer should inspect source evidence and run relevant contract checks before relying on a candidate.</p>
        <p class="mt-3">Structural candidates can be used in contract-analysis workflows subject to the relevant integration and acceptance policy. This disclosure does not assert complete language coverage, universal automatic repairs, or an unconditional pass/fail rule.</p>
      </section>
      <section><h2 class="text-2xl font-bold text-white mb-4">5. Publication record and rights</h2>
        <p>The historic v1.1 files are preserved above. The earlier manifest recorded a PDF digest that does not match the PDF available in this checkout; the revised manifest records both values without asserting which artifact was publicly served. Preserve copies and independent dated evidence when this revision actually becomes accessible. A local preparation date or a file hash alone does not prove publication.</p>
        <p class="mt-3">Copyright in this document's original expression remains with its respective owner unless separately licensed. Software is governed by its applicable licence; this disclosure does not itself grant a software licence. Sajimora branding and trademarks are addressed separately.</p>
      </section>
    </article>
    <footer class="mt-16 pt-8 border-t border-white/[0.06] text-center text-xs text-slate-500 font-mono">&copy; 2026 The Sajimora&trade; Project · <a class="text-indigo-400 underline" href="mailto:admin@sajimora.com">admin@sajimora.com</a></footer>
  </main>
</body>
</html>
'''
(site / 'whitepaper.html').write_text(head + body, encoding='utf-8', newline='\n')
pdf_hash = hashlib.sha256((archive / 'Sajimora_Technical_Whitepaper.pdf').read_bytes()).hexdigest()
html_hash = hashlib.sha256((site / 'whitepaper.html').read_bytes()).hexdigest()
manifest = {'project': 'Sajimora', 'document': 'Technical Whitepaper: Evidence-Grounded Static Analysis and Contract Verification', 'version': '1.2', 'revision_prepared_date': '2026-11-29', 'actual_publication_date': None, 'publication_status': 'local revision; public availability not verified', 'canonical_url': 'https://sajimora.com/whitepaper.html', 'html_sha256': html_hash, 'previous_version': {'version': '1.1', 'recorded_publication_date_assertion': '2026-11-01', 'recorded_pdf_sha256': '9c6a57e9446bf203712dd6f0f2e1c3ce0fb636a4316d6d5de6f387da00f01656', 'available_snapshot_pdf_sha256': pdf_hash, 'public_availability_and_original_pdf_not_verified': True}, 'contact': 'admin@sajimora.com'}
(site / 'publication-manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
(site / 'publication-manifest.txt').write_text('Sajimora technical disclosure: revision 1.2\nPrepared: 2026-11-29\nActual public availability: not verified\nCanonical URL: https://sajimora.com/whitepaper.html\nHTML SHA-256: ' + html_hash + '\nHistorical v1.1 PDF SHA-256 in this checkout: ' + pdf_hash + '\nPreviously recorded PDF SHA-256: ' + manifest['previous_version']['recorded_pdf_sha256'] + '\nThe mismatch is unresolved; neither hash proves public availability.\n', encoding='utf-8')
