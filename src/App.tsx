const categories = [
  { name: "Scholarships", detail: "Funding for your education", mark: "ED" },
  { name: "Jobs", detail: "Explore your next role", mark: "JB" },
  { name: "Internships", detail: "Build practical experience", mark: "IN" },
  { name: "Free courses", detail: "Learn useful new skills", mark: "LE" },
  { name: "Grants", detail: "Support for ideas and ventures", mark: "GR" },
  { name: "Competitions", detail: "Put your ideas into action", mark: "CO" },
];

export default function App() {
  return (
    <main>
      <header className="header">
        <a className="brand" href="/" aria-label="OpportunityGH home"><span className="brand-mark">O</span>Opportunity<span>GH</span></a>
        <nav aria-label="Main navigation">
          <a href="#categories">Categories</a>
          <a href="#how-it-works">How it works</a>
        </nav>
        <a className="header-cta" href="#categories">Explore opportunities ↗</a>
      </header>

      <section className="hero">
        <div className="hero-copy">
          <p className="eyebrow"><span /> MADE FOR AMBITION IN GHANA</p>
          <h1>Your next opportunity <em>starts here.</em></h1>
          <p className="intro">Discover scholarships, jobs, internships, training and more — gathered in one place to help you take your next step.</p>
          <form className="search" onSubmit={(event) => event.preventDefault()}>
            <span aria-hidden="true">⌕</span>
            <input aria-label="Search opportunities" placeholder="What opportunity are you looking for?" />
            <button type="submit">Explore →</button>
          </form>
          <p className="subnote">A clearer path to what comes next.</p>
        </div>
        <div className="hero-visual" role="img" aria-label="Abstract green pathway representing new opportunities">
          <div className="ring ring-a" /><div className="ring ring-b" />
          <div className="sun" /><div className="path"><span>YOUR NEXT STEP</span></div>
          <div className="float float-top"><b>✳ Keep growing</b><small>One step at a time</small></div>
          <div className="float float-bottom"><b>↗ Stay curious</b><small>Your future is in motion</small></div>
          <p className="visual-caption">POSSIBILITY IS CLOSER THAN YOU THINK</p>
        </div>
      </section>

      <section className="categories" id="categories">
        <div className="section-head"><div><p className="eyebrow">FIND YOUR DIRECTION</p><h2>Explore by category</h2></div><p>Whatever your next move looks like,<br />there's a place to begin.</p></div>
        <div className="category-grid">
          {categories.map((category) => <a className="category" href="#discover" key={category.name}>
            <span className="category-mark">{category.mark}</span>
            <span className="category-text"><b>{category.name}</b><small>{category.detail}</small></span>
            <span className="arrow">↗</span>
          </a>)}
        </div>
      </section>

      <section className="steps" id="how-it-works">
        <div><b>01 · Discover</b><p>Explore opportunities in one place.</p></div>
        <div><b>02 · Check the details</b><p>Review eligibility and original sources.</p></div>
        <div><b>03 · Take your next step</b><p>Save opportunities and track progress.</p></div>
      </section>
      <footer><a className="brand footer-brand" href="/">◈ Opportunity<span>GH</span></a><p>Helping opportunity find its way to you.</p><small>Ghana first. Possibility everywhere.</small></footer>
    </main>
  );
}
