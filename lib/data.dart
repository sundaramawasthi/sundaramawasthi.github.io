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
  'gate_cs': 'GATE CS',
  'gate_da': 'GATE DA',
  'net': 'UGC NET',
};

List<Subj> _subjects(List<List<String>> r) => [
      for (var i = 0; i < r.length; i++)
        Subj(id: r[i][0], group: r[i][1], title: r[i][2], desc: r[i][3], order: i * 10, builtIn: true),
    ];

final List<Subj> defaultSubjects = _subjects([
  ['mtech-algorithms', 'mtech', 'Algorithms', 'MCSC0014: sorting, divide and conquer, greedy, dynamic programming, graphs, complexity'],
  ['mtech-data-analytics', 'mtech', 'Data Analytics', 'MCSC0013: probability, distributions, statistics, queueing, Markov chains'],
  ['mtech-data-science', 'mtech', 'Data Science', 'Python, Pandas, NumPy, visualisation, SQL and workflows'],
  ['mtech-machine-learning', 'mtech', 'Machine Learning', 'MCSE0007: regression, classification, SVM, ensembles, clustering, neural networks'],
  ['mtech-ai-expert-systems', 'mtech', 'AI and Expert Systems', 'MCSC1007: search, logic, fuzzy sets, genetic algorithms, neural networks'],
  ['mtech-research-methodology', 'mtech', 'Research Methodology', 'MCSE0010: research design, literature review, writing and ethics'],
  ['mtech-soft-skills', 'mtech', 'Soft Skills', 'Communication and professional skills'],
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
  ['net-paper-1', 'net', 'UGC NET Paper 1', 'Teaching and research aptitude'],
  ['net-paper-2-cs', 'net', 'UGC NET Paper 2: Computer Science', 'Computer science and applications'],
]);

// Row layout: title, subtitle, body, url, tag, image
List<Item> _mk(String section, List<List<String>> r) => [
      for (var i = 0; i < r.length; i++)
        Item(
          id: section + '-' + i.toString(),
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
const _og = 'https://opengraph.githubassets.com/1/sundaramawasthi/';

List<String> _project(String name, String desc, String tag) => [name, '', desc, _gh + name, tag, _og + name];

List<String> _video(String id, String title, String tag) =>
    [title, '', '', 'https://www.youtube.com/watch?v=' + id, tag, 'https://i.ytimg.com/vi/' + id + '/hqdefault.jpg'];

final List<Item> defaultItems = [
  ..._mk('education', [
    ['M.Tech, Computer Science and Engineering', 'GLA University, Mathura', 'Jul 2026 – Aug 2028', '', 'Pursuing'],
    ['Diploma in Elementary Education (D.El.Ed)', 'Ramarpit Mahavidhalaya', 'Sep 2023 – present', '', 'Pursuing'],
    ['B.Tech, Computational Science', 'Sagar Institute of Technology and Management, Barabanki', 'Completed Aug 2022 · CGPA 7.8/10', '', 'Completed'],
  ]),
  ..._mk('experience', [
    ['Data Science with Python intern', 'Maincrafts Technology · Sep – Dec 2025', 'Remote internship in data science with Python.', '', 'Internship'],
    ['AI Writing Evaluator and Trainer', 'Outlier · Aug 2024 – Apr 2025', 'Freelance, remote.', '', 'Freelance'],
    ['Flutter App Developer intern', 'GreetsApp · Dec 2021 – Mar 2022', 'App development with Flutter and Dart.', '', 'Internship'],
  ]),
  ..._mk('certs', [
    ['Introduction to Cybersecurity', 'Cisco Networking Academy · Jul 2026', '', '', 'Security'],
    ['Deloitte Australia Data Analytics Job Simulation', 'Forage · Sep 2025', '', '', 'Data analytics'],
    ['Introduction to Data Science Job Simulation', 'Commonwealth Bank (Forage) · Aug 2025', '', '', 'Data science'],
    ['Data Visualization: Empowering Business with Effective Insights', 'Forage · Aug 2025', '', '', 'Visualisation'],
    ['Internship certificate: Data Science with Python', 'Maincrafts Technology · Dec 2025', '', '', 'Internship'],
    ['SQL Programming', 'LinkedIn · Oct 2021', '', '', 'SQL'],
    ['Online Quiz on Programming', 'K.S. Rangasamy College of Arts and Science · Jun 2021', '', '', 'Programming'],
    ['National Cadet Corps certificate', 'Ministry of Defence, India · 2017', '', '', 'NCC'],
  ]),
  ..._mk('projects', [
    _project('Algorithms-lab', '16 Python experiments from the Computability and Complexity of Algorithms lab, with the lab file and complexity notes.', 'Python'),
    _project('Data-analytics-project', 'Seattle weather analysis: Pandas, statistics and hypothesis testing in a Jupyter notebook.', 'Python'),
    _project('AI-ML-Journey', 'Learning roadmap from prerequisites to real-world AI/ML projects: Python, Math and ML.', 'Learning'),
    _project('Cyber-Security', 'Journey of cyber security, learning in public.', 'Learning'),
    _project('Taskmanager', 'Productivity and task manager app built with Flutter.', 'Flutter'),
    _project('IMG_SCANNER-Collegeproject', 'Image scanning and enhancement app built with Flutter (college project).', 'Flutter'),
    _project('Flutter-Development-Assignment', 'MyInfo profile app built with Flutter and GetX state management.', 'Flutter'),
    _project('Object-detector', 'Flutter object detection app using the camera and TensorFlow Lite.', 'Flutter'),
    _project('saas-Landing-Page', 'Responsive SaaS landing page in HTML and CSS.', 'Web'),
    _project('UI-UX-Designe-NexoralandingPage', 'UI/UX design of the Nexora landing page.', 'Design'),
    _project('Basti-ki-Pathshala', 'Social-impact web platform.', 'Web'),
  ]),
  ..._mk('research', [
    ['Idea-to-Visual AI', 'Research in progress', 'Research in progress.', '', 'In progress'],
    ['AI and machine learning for inflation forecasting', 'Literature review', 'A literature review of recent work on forecasting inflation with machine learning, deep learning and generative AI.', '', 'Literature review'],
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
    ['Does yesterday\'s rain predict tomorrow\'s?', '', 'Four years of Seattle weather, analysed in Python.', 'https://www.linkedin.com/pulse/does-yesterdays-rain-predict-tomorrows-what-4-years-seattle-awasthi--lzksc/', 'Data analysis'],
    ['Matplotlib: data visualization', '', 'Charts, histograms, scatter plots and subplots.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-matplotlib-data-visualization-charts-awasthi--0jhwc/', 'Visualisation'],
    ['Pandas: DataFrames and cleaning', '', 'Filtering, GroupBy, merging and preparation.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-pandas-dataframes-data-cleaning-groupby-awasthi--z6fkc/', 'Pandas'],
    ['NumPy day 11: math, NaN and saving arrays', '', 'Mathematical operations, statistics, broadcasting.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-11-numpy-mathematical-nan-saving-awasthi--sejgc/', 'NumPy'],
    ['NumPy day 10: indexing and slicing', '', 'Indexing, reshaping, stacking and splitting.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-10-numpy-array-indexing-slicing-awasthi--jfhsc/', 'NumPy'],
    ['NumPy day 9: basics and array creation', '', 'Getting started with arrays.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-9-numpy-basics-array-creation-awasthi--entic/', 'NumPy'],
    ['Day 8: exception handling in Python', '', 'try, except and custom errors.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-8-exception-handling-python-sundram-awasthi--qltcc/', 'Python'],
    ['Day 7: basic OOP in Python', '', 'Classes, objects and inheritance.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-7-basic-oops-python-final-sundram-awasthi--vedbc/', 'Python'],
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
    _video('Z5mZcPe7s8s', 'Salient features of the Indian Constitution', 'Polity'),
    _video('Hg6f42GvEPU', 'Functions of the RBI', 'Economy'),
    _video('4K1vTSK7c1Y', 'Monetary Policy Committee (RBI)', 'Economy'),
    _video('yF6xJOnVSX8', 'Reserve Bank of India (economy)', 'Economy'),
    _video('N__eCMSBplQ', 'Introduction: course for civil aspirants', 'UPSC'),
  ]),
];

const defaultProfile = <String, String>{
  'greeting': 'Hello, I am',
  'name': 'Sundram Awasthi',
  'roles': 'M.Tech CSE student, AI/ML learner, Data analyst, Flutter developer, Educator on YouTube',
  'bio': 'M.Tech CSE student at GLA University working on AI/ML and data analytics. I build with Python, SQL and Flutter, write a weekly learning newsletter, teach on YouTube and share my notes openly.',
  'photo': '',
  'skills': 'Python, SQL, Pandas, NumPy, Matplotlib, Power BI, Tableau, Data cleaning, Statistics, Machine learning, Flutter, Dart, Firebase, Git, HTML and CSS',
  'currently': 'Studying M.Tech subjects and preparing for GATE CS; notes are in Documents.\nIdea-to-Visual AI: research in progress.\nReading literature on AI and machine learning for inflation forecasting.\nPublishing the weekly newsletter and lessons on YouTube.',
  'newsletterCount': '13',
  'newsletterUrl': 'https://www.linkedin.com/newsletters/ai-ml-prerequisites-journeyai-7411057843367411712/',
  'github': 'https://github.com/sundaramawasthi',
  'linkedin': 'https://www.linkedin.com/in/sundram-awasthi-97603b20b/',
  'youtube': 'https://www.youtube.com/@TechGSwithSundram',
  'email': 'sundramjob@gmail.com',
  'footer': '© 2026 Sundram Awasthi. Notes are shared for learning; please credit the source.',
  'sec_about_t': 'About',
  'sec_about_s': 'Education, skills and what I am doing now.',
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
  'sec_writing_t': 'Newsletter',
  'sec_writing_s': 'AI/ML Prerequisites Journey: a weekly newsletter on Python, math, NumPy, Pandas and visualisation.',
  'sec_videos_t': 'YouTube',
  'sec_videos_s': 'TechGS with Sundram: Python, data science, quantitative aptitude and civil services topics.',
  'sec_documents_t': 'Documents',
  'sec_documents_s': 'Study notes by subject. Open a subject to see its notes.',
  'sec_contact_t': 'Contact',
  'sec_contact_s': 'Open to internships and collaboration in AI/ML and data analytics.',
};
