// Built-in content. Everything here can be edited, hidden or extended from the
// site itself after signing in as admin; changes are stored in Firestore.

String str(Map<String, dynamic> m, String k, String d) {
  final v = m[k];
  return v is String ? v : d;
}

num numOf(Map<String, dynamic> m, String k, num d) {
  final v = m[k];
  return v is num ? v : d;
}

class Item {
  final String id, section, title, subtitle, body, url, img, tag;
  final num order;
  final bool builtIn;
  const Item({
    required this.id,
    required this.section,
    this.title = '',
    this.subtitle = '',
    this.body = '',
    this.url = '',
    this.img = '',
    this.tag = '',
    this.order = 0,
    this.builtIn = false,
  });

  Item merge(Map<String, dynamic> m) => Item(
        id: id,
        section: str(m, 'section', section),
        title: str(m, 'title', title),
        subtitle: str(m, 'subtitle', subtitle),
        body: str(m, 'body', body),
        url: str(m, 'url', url),
        img: str(m, 'img', img),
        tag: str(m, 'tag', tag),
        order: numOf(m, 'order', order),
        builtIn: builtIn,
      );
}

class Subj {
  final String id, group, title, desc, img;
  final num order;
  final bool builtIn;
  const Subj({
    required this.id,
    required this.group,
    required this.title,
    this.desc = '',
    this.img = '',
    this.order = 0,
    this.builtIn = false,
  });

  Subj merge(Map<String, dynamic> m) => Subj(
        id: id,
        group: str(m, 'group', group),
        title: str(m, 'title', title),
        desc: str(m, 'desc', desc),
        img: str(m, 'img', img),
        order: numOf(m, 'order', order),
        builtIn: builtIn,
      );
}

const groups = <String, String>{
  'mtech': 'M.Tech',
  'net': 'UGC NET',
  'gate_cs': 'GATE CS',
  'gate_da': 'GATE DA',
};

List<Subj> _subjects(List<List<String>> r) => [
      for (var i = 0; i < r.length; i++)
        Subj(id: r[i][0], group: r[i][1], title: r[i][2], desc: r[i][3], order: i * 10, builtIn: true),
    ];

final List<Subj> defaultSubjects = _subjects([
  ['mtech-algorithms', 'mtech', 'Algorithms', 'Sorting, divide and conquer, greedy, dynamic programming, graphs and complexity'],
  ['mtech-data-analytics', 'mtech', 'Data Analytics', 'Probability, distributions, statistics, queueing and Markov chains'],
  ['mtech-data-science', 'mtech', 'Data Science', 'Python, Pandas, NumPy, visualisation, SQL and workflows'],
  ['mtech-machine-learning', 'mtech', 'Machine Learning', 'Regression, classification, SVM, ensembles, clustering and neural networks'],
  ['mtech-ai-expert-systems', 'mtech', 'AI and Expert Systems', 'Search, logic, fuzzy sets, genetic algorithms and neural networks'],
  ['mtech-research-methodology', 'mtech', 'Research Methodology', 'Research design, literature review, writing and ethics'],
  ['mtech-soft-skills', 'mtech', 'Soft Skills', 'Communication and professional skills'],
  ['mtech-image-processing', 'mtech', 'Image Processing and Analysis', 'Semester II: enhancement, filtering, segmentation and image features'],
  ['mtech-computer-vision', 'mtech', 'Computer Vision', 'Semester II: camera geometry, features, detection, tracking and depth'],
  ['mtech-deep-learning', 'mtech', 'Deep Learning', 'Semester II: neural networks, CNNs, sequence models and transformers'],
  ['mtech-big-data', 'mtech', 'Big Data and Scalable Algorithms', 'Semester II: distributed storage, MapReduce, NoSQL and scalable algorithms'],
  ['net-teaching-research', 'net', 'Teaching and Research Aptitude', 'Paper 1: teaching, learning, research methods and ethics'],
  ['net-reasoning-di-ict', 'net', 'Reasoning, Data Interpretation and ICT', 'Paper 1: mathematical and logical reasoning, data interpretation, ICT'],
  ['net-communication-env-education', 'net', 'Communication, Environment and Higher Education', 'Paper 1: comprehension, communication, people and environment, higher education system'],
  ['net-discrete-structures', 'net', 'Discrete Structures and Optimization', 'Logic, sets, graphs, combinatorics, linear programming'],
  ['net-computer-architecture', 'net', 'Computer System Architecture', 'Digital logic, data representation, CPU, memory and I/O'],
  ['net-programming-languages', 'net', 'Programming Languages and Computer Graphics', 'C, C++, Java concepts and graphics fundamentals'],
  ['net-dbms', 'net', 'Database Management Systems', 'ER model, SQL, normalisation, transactions, data warehousing'],
  ['net-os', 'net', 'System Software and Operating Systems', 'Processes, scheduling, memory, files and system software'],
  ['net-software-engineering', 'net', 'Software Engineering', 'Process models, requirements, design, testing and maintenance'],
  ['net-dsa', 'net', 'Data Structures and Algorithms', 'Data structures, design techniques and complexity'],
  ['net-toc-compilers', 'net', 'Theory of Computation and Compilers', 'Automata, grammars, Turing machines and compiler phases'],
  ['net-networks', 'net', 'Data Communication and Computer Networks', 'Transmission, layers, routing, TCP/IP and security'],
  ['net-ai', 'net', 'Artificial Intelligence', 'Search, knowledge representation, planning, NLP and fuzzy logic'],
  ['gate-engineering-mathematics', 'gate_cs', 'Engineering Mathematics', 'Linear algebra, calculus, probability and statistics'],
  ['gate-discrete-mathematics', 'gate_cs', 'Discrete Mathematics', 'Logic, sets, relations, graph theory and combinatorics'],
  ['gate-digital-logic', 'gate_cs', 'Digital Logic', 'Boolean algebra, combinational and sequential circuits'],
  ['gate-coa', 'gate_cs', 'Computer Organization and Architecture', 'Machine instructions, pipelining, memory, I/O'],
  ['gate-programming-ds', 'gate_cs', 'Programming and Data Structures', 'C programming, arrays, stacks, queues, trees, hashing'],
  ['gate-algorithms', 'gate_cs', 'Algorithms', 'Analysis, sorting, searching, greedy, dynamic programming'],
  ['gate-toc', 'gate_cs', 'Theory of Computation', 'Automata, regular and context-free languages, Turing machines'],
  ['gate-compiler-design', 'gate_cs', 'Compiler Design', 'Lexing, parsing, syntax-directed translation, code generation'],
  ['gate-os', 'gate_cs', 'Operating Systems', 'Processes, scheduling, synchronisation, memory, file systems'],
  ['gate-dbms', 'gate_cs', 'Databases', 'ER model, relational algebra, SQL, normalisation, transactions'],
  ['gate-networks', 'gate_cs', 'Computer Networks', 'Layers, routing, TCP/IP, application protocols'],
  ['gate-aptitude', 'gate_cs', 'General Aptitude', 'Verbal, quantitative and analytical reasoning'],
  ['da-probability-statistics', 'gate_da', 'Probability and Statistics', 'Distributions, inference, hypothesis testing'],
  ['da-linear-algebra', 'gate_da', 'Linear Algebra', 'Vector spaces, eigenvalues, decompositions'],
  ['da-calculus-optimization', 'gate_da', 'Calculus and Optimization', 'Gradients, convex optimization'],
  ['da-programming-dsa', 'gate_da', 'Programming, Data Structures and Algorithms', 'Python, data structures, algorithm design'],
  ['da-dbms-warehousing', 'gate_da', 'Database Management and Warehousing', 'SQL, normalisation, data warehousing'],
  ['da-machine-learning', 'gate_da', 'Machine Learning', 'Supervised and unsupervised learning'],
  ['da-ai', 'gate_da', 'Artificial Intelligence', 'Search, logic, reasoning under uncertainty'],
]);

String _slug(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().codeUnits) {
    final ok = (c >= 97 && c <= 122) || (c >= 48 && c <= 57);
    b.writeCharCode(ok ? c : 45);
  }
  var out = b.toString();
  while (out.contains('--')) {
    out = out.replaceAll('--', '-');
  }
  out = out.replaceAll(RegExp(r'^-+|-+$'), '');
  return out.length > 48 ? out.substring(0, 48) : out;
}

// Row layout: title, subtitle, body, url, tag, image. The id comes from the title,
// so reordering or removing built-in rows never moves edits to another card.
List<Item> _mk(String section, List<List<String>> r) => [
      for (var i = 0; i < r.length; i++)
        Item(
          id: section + '-' + _slug(r[i][0]),
          section: section,
          title: r[i][0],
          subtitle: r[i][1],
          body: r[i][2],
          url: r[i][3],
          tag: r[i][4],
          img: r[i].length > 5 ? r[i][5] : '',
          order: i * 10,
          builtIn: true,
        ),
    ];

const _gh = 'https://github.com/sundaramawasthi/';
const _li = 'https://www.linkedin.com/pulse/';

List<String> _project(String name, String desc, String tag) => [name, '', desc, _gh + name, tag];

List<String> _video(String id, String title, String tag) =>
    [title, '', '', 'https://www.youtube.com/watch?v=' + id, tag, 'https://i.ytimg.com/vi/' + id + '/hqdefault.jpg'];

final List<Item> defaultItems = [
  ..._mk('education', [
    ['M.Tech, Computer Science and Engineering', 'GLA University, Mathura', 'Jul 2026 – Aug 2028', '', 'Pursuing'],
    ['Diploma in Elementary Education (D.El.Ed)', 'Ramarpit Mahavidhalaya, Barabanki', 'Batch 2023 · Completed 2026', '', 'Completed'],
    ['B.Tech, Computational Science', 'Sagar Institute of Technology and Management, Barabanki', 'Completed Aug 2022 · CGPA 7.8/10', '', 'Completed'],
  ]),
  ..._mk('achievements', [
    ['Qualified UPTET 2026', 'UPESSC · Primary level · Aug 2026', 'Passed the Uttar Pradesh Teacher Eligibility Test 2026 for the primary level.', '', 'Teaching'],
    ['400+ subscribers on each newsletter', 'LinkedIn', 'AI/ML Prerequisites Journey and Know With Me are published weekly on LinkedIn.', '', 'Writing'],
    ['Evaluated 100+ AI responses', 'Outlier · 2024 – 2025', 'Rated AI-generated answers for accuracy and clarity and gave structured feedback to improve language models.', '', 'AI'],
  ]),
  ..._mk('experience', [
    ['Data Science with Python intern', 'Maincrafts Technology · Sep – Dec 2025', 'Remote internship in data science with Python.', 'https://drive.google.com/file/d/1Zu0dum_l0WyoZER5b9khYG_Kp2EAasLS/view', 'Internship'],
    ['AI Writing Evaluator and Trainer', 'Outlier · Aug 2024 – Apr 2025', 'Reviewed and rated AI-generated responses for accuracy and clarity, and gave structured feedback to improve language models.', '', 'Freelance'],
    ['Flutter App Developer intern', 'GreetsApp (Zoob Labs) · Dec 2021 – Mar 2022', 'Built reusable UI components, fixed issues and helped ship feature updates for GreetsApp.', '', 'Internship'],
  ]),
  ..._mk('certs', [
    ['Introduction to Cybersecurity', 'Cisco Networking Academy · Jul 2026', '', '', 'Security'],
    ['Deloitte Australia Data Analytics Job Simulation', 'Forage · Sep 2025', '', 'https://www.theforage.com/completion-certificates/9PBTqmSxAf6zZTseP/io9DzWKe3PTsiS6GG_9PBTqmSxAf6zZTseP_vEDcbrMvS3okYxmCK_1759223290164_completion_certificate.pdf', 'Data analytics'],
    ['Introduction to Data Science Job Simulation', 'Commonwealth Bank (Forage) · Aug 2025', '', 'https://forage-uploads-prod.s3.amazonaws.com/completion-certificates/2sNmYuurxgpFYawco/smwfytX3mcLboA9bf_2sNmYuurxgpFYawco_vEDcbrMvS3okYxmCK_1756137061776_completion_certificate.pdf', 'Data science'],
    ['Data Visualization: Empowering Business with Effective Insights', 'Forage · Aug 2025', '', 'https://forage-uploads-prod.s3.amazonaws.com/completion-certificates/ifobHAoMjQs9s6bKS/MyXvBcppsW2FkNYCX_ifobHAoMjQs9s6bKS_vEDcbrMvS3okYxmCK_1756113111544_completion_certificate.pdf', 'Visualisation'],
    ['Internship certificate: Data Science with Python', 'Maincrafts Technology · Dec 2025', '', 'https://drive.google.com/file/d/1Zu0dum_l0WyoZER5b9khYG_Kp2EAasLS/view', 'Internship'],
    ['CCC: Course on Computer Concepts', 'NIELIT · Sep 2024', '', '', 'Computer'],
    ['Learning Python', 'Certificate of completion', '', 'https://drive.google.com/file/d/1icrZbSDRKsQXhsvrmZdEV1tosOhkB5r1/view', 'Python'],
    ['SQL Programming', 'LinkedIn · Oct 2021', '', '', 'SQL'],
    ['Online Quiz on Programming', 'K.S. Rangasamy College of Arts and Science · Jun 2021', '', 'https://drive.google.com/file/d/1rp92C6pyeAow9XCoZqmB6-dhsMOt1kJn/view', 'Programming'],
    ['Sports certificate', 'Sagar Institute of Technology and Management · Jun 2019', '', '', 'Sports'],
    ['National Cadet Corps certificate', 'Ministry of Defence, India · 2017', '', '', 'NCC'],
  ]),
  ..._mk('projects', [
    _project('Algorithms-lab', '16 Python experiments from the Computability and Complexity of Algorithms lab, with the lab file and complexity notes.', 'Python'),
    _project('Data-analytics-project', 'Seattle weather analysis on 1,461 daily records: Pandas, probability, statistics and hypothesis testing in a Jupyter notebook.', 'Python'),
    _project('AI-ML-Journey', 'An 18-chapter Python course I built for AI/ML: language basics, NumPy, Pandas and Matplotlib, with lesson scripts and solved homework.', 'Learning'),
    _project('Cyber-Security', 'Cyber security learning in public, with a routed network lab built in Cisco Packet Tracer.', 'Learning'),
    _project('Taskmanager', 'Task manager app built with Flutter, Firebase and Riverpod: login, task filters and real-time updates.', 'Flutter'),
    _project('IMG_SCANNER-Collegeproject', 'Image scanning and enhancement app built with Flutter (college project).', 'Flutter'),
    _project('Flutter-Development-Assignment', 'MyInfo profile app built with Flutter and GetX state management.', 'Flutter'),
    _project('Object-detector', 'Flutter object detection app using the camera and TensorFlow Lite.', 'Flutter'),
    _project('saas-Landing-Page', 'Responsive SaaS landing page in HTML and CSS.', 'Web'),
    _project('UI-UX-Designe-NexoralandingPage', 'UI/UX design of the Nexora landing page.', 'Design'),
    _project('Basti-ki-Pathshala', 'NGO volunteer app built with Flutter: learn about the NGO and sign up as a volunteer.', 'Flutter'),
  ]),
  ..._mk('research', [
    ['Reliable spatial reasoning in multimodal AI', 'M.Tech research direction · from 2027', 'AI models can describe a picture well and still be wrong about what is near and what is far. I plan to study how their answers can be checked with real geometry, and when that check can be trusted. At the planning and reading stage; no results yet.', '', 'Planned'],
    ['Idea-to-Visual AI', 'Research in progress', 'Research in progress.', '', 'In progress'],
    ['AI and machine learning for inflation forecasting', 'Review paper · Dec 2026', 'A Focused Review of Indian Consumer Price Index Inflation Forecasting and Emerging Large Language Model-Based Macroeconomic Nowcasting. Compares studies from 2019 to 2026 that forecast CPI inflation with statistical, machine learning, text and LLM methods. With Rajesh Kumar Tripathi and Rishi Agarwal, GLA University. Click to read the paper.', 'https://sundramportfolios.netlify.app/papers/Sundram-Awasthi-CPI-Inflation-Review-Paper-2026.pdf', 'Review paper'],
  ]),
  ..._mk('papers', [
    ['Artificial Intelligence and Inflation Forecasts', 'Faria-e-Castro, M. and Leibovici, F. (2024)', 'Federal Reserve Bank of St. Louis Review, 106(12)', '', 'Paper'],
    ['ChatMacro: Evaluating Inflation Forecasts of Generative AI', 'Alam, M. J., Boyle, S., Li, H. and Sekhposyan, T. (2026)', 'Working paper', '', 'Paper'],
    ['Predicting CPI Inflation in India: Combining Forecasts from a Suite of Statistical and Machine Learning Models', 'Mohan, R., Hasan, S., Roy, S., Sarkar, S. and John, J. (2025)', 'RBI Bulletin, June 2025', '', 'Paper'],
    ['Inflation Forecasting in India: Are Machine Learning Techniques Useful?', 'Singh, N. and Bhoi, B. B. (2022)', 'RBI Occasional Papers, 43(2)', '', 'Paper'],
    ['Alternative Inflation Forecasting Models for India: What Performs Better in Practice?', 'Jose, J., Shekhar, H., Kundu, S., Kishore, V. and Bhoi, B. B. (2021)', 'RBI Occasional Papers, 42(1)', '', 'Paper'],
    ['Inflation Forecast Combinations: The Indian Experience', 'John, J., Singh, S. and Kapur, M. (2020)', 'RBI Working Paper 11/2020', '', 'Paper'],
  ]),
  ..._mk('newsletter', [
    ['Does yesterday\'s rain predict tomorrow\'s?', '', 'Four years of Seattle weather, analysed in Python.', _li + 'does-yesterdays-rain-predict-tomorrows-what-4-years-seattle-awasthi--lzksc/', 'Data analysis'],
    ['Matplotlib: data visualization', '', 'Charts, histograms, scatter plots and subplots.', _li + 'ai-ml-prerequisites-matplotlib-data-visualization-charts-awasthi--0jhwc/', 'Visualisation'],
    ['Pandas: DataFrames and cleaning', '', 'Filtering, GroupBy, merging and preparation.', _li + 'ai-ml-prerequisites-pandas-dataframes-data-cleaning-groupby-awasthi--z6fkc/', 'Pandas'],
    ['NumPy day 11: math, NaN and saving arrays', '', 'Mathematical operations, statistics, broadcasting.', _li + 'ai-ml-prerequisites-day-11-numpy-mathematical-nan-saving-awasthi--sejgc/', 'NumPy'],
    ['NumPy day 10: indexing and slicing', '', 'Indexing, reshaping, stacking and splitting.', _li + 'ai-ml-prerequisites-day-10-numpy-array-indexing-slicing-awasthi--jfhsc/', 'NumPy'],
    ['NumPy day 9: basics and array creation', '', 'Getting started with arrays.', _li + 'ai-ml-prerequisites-day-9-numpy-basics-array-creation-awasthi--entic/', 'NumPy'],
    ['Day 8: exception handling in Python', '', 'try, except and custom errors.', _li + 'ai-ml-prerequisites-day-8-exception-handling-python-sundram-awasthi--qltcc/', 'Python'],
    ['Day 7: basic OOP in Python', '', 'Classes, objects and inheritance.', _li + 'ai-ml-prerequisites-day-7-basic-oops-python-final-sundram-awasthi--vedbc/', 'Python'],
    ['Day 6: structured, reusable Python applications', '', 'Object-oriented programming foundations.', _li + 'ai-ml-prerequisites-day-6building-structured-reusable-awasthi--xop2c/', 'Python'],
    ['Day 5: file handling, functions and recursion', '', 'Python foundations.', _li + 'ai-ml-prerequisites-day-5-file-handling-functions-sundram-awasthi--iusoc/', 'Python'],
    ['Day 4: dictionaries, sets and loops', '', 'Python foundations.', _li + 'ai-ml-prerequisites-day-4-python-dictionaries-sets-loops-awasthi--gernc/', 'Python'],
    ['Day 2 and 3: strings, lists and tuples', '', 'Python foundations.', _li + 'ai-ml-prerequisites-day-2-3-python-strings-lists-tuples-awasthi--luuxc/', 'Python'],
    ['Python foundations: learning in public', '', 'The first edition of the series.', _li + 'ai-ml-prerequisites-python-foundations-learning-public-awasthi--tq0rc/', 'Python'],
  ]),
  ..._mk('knowwithme', [
    ['Maharana Pratap: the warrior who never bowed', '', 'Courage, resilience and leadership from his life.', _li + 'maharana-pratap-warrior-who-never-bowed-sundram-awasthi--pcjyc/', 'History'],
    ['Reserve Bank of India', '', 'Structure, key roles and leadership of the RBI.', _li + 'reserve-bank-india-sundram-awasthi--exb7c/', 'Economy'],
    ['R.S. Gyaan', '', 'An edition of Know With Me.', _li + 'rsgyaan-sundram-awasthi--3tjnc/', 'General'],
    ['China-Pakistan Economic Corridor (CPEC)', '', 'What the corridor is and why it matters.', _li + 'china-pakistan-economic-corridor-cpec-sundram-awasthi--mb9vc/', 'International relations'],
    ['Impact of COVID-19 on the Indian economy', '', 'How the pandemic affected India\'s economy.', _li + 'impact-covid-19-indian-economy-sundram-awasthi-/', 'Economy'],
    ['Nelson Mandela: the man who changed the world?', '', 'A look at his life and legacy.', _li + 'do-you-consider-nelson-mandela-man-who-changed-world-sundram-awasthi-/', 'History'],
    ['Did you know how banks work?', '', 'Banking basics explained simply.', _li + 'did-you-know-how-banks-work-sundram-awasthi-/', 'Economy'],
    ['Growth and development of the economy', '', 'The difference between growth and development.', _li + 'know-growth-development-economy-sundram-awasthi-/', 'Economy'],
    ['ICOR: Incremental Capital Output Ratio', '', 'What ICOR measures and how to read it.', _li + 'know-icor-incremental-capital-output-ratio-sundram-awasthi-/', 'Economy'],
  ]),
  ..._mk('videos', [
    _video('Z5UhGqmyXJQ', 'Python: slicing, string functions and conditional statements', 'Python'),
    _video('7DGdJIzXbdY', 'Python: input, type conversion, type casting and indexing', 'Python'),
    _video('Y3HrYbcDPJE', 'Python basic to advanced: lecture 1', 'Python'),
    _video('VZ0lwC7tRk4', 'Day 1: simplification, approximation and number series', 'Aptitude'),
    _video('20pXmFAUy8Y', 'Calculate squares within seconds: part 2', 'Aptitude'),
    _video('sSftLr8LguQ', 'Calculate squares and multiplication within seconds: part 1', 'Aptitude'),
    _video('i0EL1uu05yI', 'Fast calculation using the base approach', 'Aptitude'),
    _video('hYtQvXO5ZCU', 'Techniques used with traditional data in data science, and data types', 'Data science'),
    _video('U8WRpaJwUDQ', 'What is data science? Data, team, business and processes', 'Data science'),
    _video('h-O1eG6nUgg', 'Journey of data science: introduction', 'Data science'),
    _video('Hg6f42GvEPU', 'Functions of the RBI', 'Economy'),
    _video('4K1vTSK7c1Y', 'Monetary Policy Committee (RBI)', 'Economy'),
    _video('yF6xJOnVSX8', 'Reserve Bank of India (economy)', 'Economy'),
  ]),
];

const defaultProfile = <String, String>{
  'greeting': 'Hello, I am',
  'name': 'Sundram Awasthi',
  'roles': 'M.Tech CSE student, AI and computer vision learner, Data analyst, Flutter developer, Educator on YouTube',
  'bio': 'M.Tech CSE student at GLA University working on AI/ML and data analytics, now moving into computer vision and multimodal AI. I build with Python, SQL and Flutter, write a weekly learning newsletter, teach on YouTube and share my notes openly.',
  'photo': '',
  'skills': 'Python, SQL, Pandas, NumPy, Matplotlib, Power BI, Tableau, Data cleaning, Statistics, Machine learning, Flutter, Dart, Firebase, Git, HTML and CSS',
  'currently': 'Preparing for UGC NET (Computer Science).\nM.Tech Semester II: Computer Vision, Deep Learning, Image Processing and Big Data.\nPlanning a road-scene recognition project and reading research papers on spatial reasoning in AI.\nIdea-to-Visual AI: research in progress.\nPublishing the weekly newsletter and lessons on YouTube.',
  'newsletterUrl': 'https://www.linkedin.com/newsletters/ai-ml-prerequisites-journeyai-7411057843367411712/',
  'knowwithmeUrl': 'https://www.linkedin.com/newsletters/know-with-me-7097213732186918912/',
  'github': 'https://github.com/sundaramawasthi',
  'linkedin': 'https://www.linkedin.com/in/sundram-awasthi-97603b20b/',
  'youtube': 'https://www.youtube.com/@TechGSwithSundram',
  'email': 'sundramjob@gmail.com',
  'footer': '© 2026 Sundram Awasthi. Notes are shared for learning; please credit the source.',
  'sec_about_t': 'About',
  'sec_about_s': 'Education, skills and what I am doing now.',
  'sec_achievements_t': 'Achievements',
  'sec_achievements_s': 'Exams, milestones and recognition.',
  'sec_experience_t': 'Experience',
  'sec_experience_s': 'Internships and freelance work.',
  'sec_certs_t': 'Certificates',
  'sec_certs_s': 'Courses and job simulations I have completed.',
  'sec_projects_t': 'Projects',
  'sec_projects_s': 'Open source on GitHub. Tap a card to open it.',
  'sec_research_t': 'Research',
  'sec_research_s': 'What I am exploring.',
  'sec_papers_t': 'Literature review: papers read',
  'sec_papers_s': 'Recent work on AI and machine learning for inflation forecasting.',
  'sec_writing_t': 'Newsletters',
  'sec_writing_s': 'Two weekly newsletters on LinkedIn. Open one to scroll through its editions.',
  'sec_newsletter_t': 'AI/ML Prerequisites Journey',
  'sec_newsletter_s': 'Python, math, NumPy, Pandas and visualisation for AI and ML.',
  'sec_knowwithme_t': 'Know With Me',
  'sec_knowwithme_s': 'Economy, political science, history and international relations.',
  'sec_videos_t': 'YouTube',
  'sec_videos_s': 'TechGS with Sundram: Python, data science, quantitative aptitude and economy.',
  'sec_documents_t': 'Documents',
  'sec_documents_s': 'Study notes by subject. Open a subject to see its notes.',
  'sec_contact_t': 'Contact',
  'sec_contact_s': 'Open to internships and collaboration in AI/ML, computer vision and data analytics.',
};
