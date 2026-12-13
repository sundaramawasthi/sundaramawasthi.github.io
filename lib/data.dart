class Subj {
  final String id, group, title, desc;
  const Subj(this.id, this.group, this.title, this.desc);
}

const groups = <String, String>{
  'mtech': 'M.Tech',
  'gate_cs': 'GATE CS',
  'gate_da': 'GATE DA',
  'net': 'UGC NET',
};

const defaultSubjects = <Subj>[
  Subj('mtech-algorithms', 'mtech', 'Algorithms', 'MCSC0014: sorting, divide and conquer, greedy, dynamic programming, graphs, complexity'),
  Subj('mtech-data-analytics', 'mtech', 'Data Analytics', 'MCSC0013: probability, distributions, statistics, queueing, Markov chains'),
  Subj('mtech-data-science', 'mtech', 'Data Science', 'Python, Pandas, NumPy, visualisation, SQL and workflows'),
  Subj('mtech-machine-learning', 'mtech', 'Machine Learning', 'MCSE0007: regression, classification, SVM, ensembles, clustering, neural networks'),
  Subj('mtech-ai-expert-systems', 'mtech', 'AI and Expert Systems', 'MCSC1007: search, logic, fuzzy sets, genetic algorithms, neural networks'),
  Subj('mtech-research-methodology', 'mtech', 'Research Methodology', 'MCSE0010: research design, literature review, writing and ethics'),
  Subj('mtech-soft-skills', 'mtech', 'Soft Skills', 'Communication and professional skills'),
  Subj('gate-engineering-mathematics', 'gate_cs', 'Engineering Mathematics', 'Linear algebra, calculus, probability and statistics'),
  Subj('gate-discrete-mathematics', 'gate_cs', 'Discrete Mathematics', 'Logic, sets, relations, graph theory and combinatorics'),
  Subj('gate-digital-logic', 'gate_cs', 'Digital Logic', 'Boolean algebra, combinational and sequential circuits'),
  Subj('gate-coa', 'gate_cs', 'Computer Organization and Architecture', 'Machine instructions, pipelining, memory, I/O'),
  Subj('gate-programming-ds', 'gate_cs', 'Programming and Data Structures', 'C programming, arrays, stacks, queues, trees, hashing'),
  Subj('gate-algorithms', 'gate_cs', 'Algorithms', 'Analysis, sorting, searching, greedy, dynamic programming'),
  Subj('gate-toc', 'gate_cs', 'Theory of Computation', 'Automata, regular and context-free languages, Turing machines'),
  Subj('gate-compiler-design', 'gate_cs', 'Compiler Design', 'Lexing, parsing, syntax-directed translation, code generation'),
  Subj('gate-os', 'gate_cs', 'Operating Systems', 'Processes, scheduling, synchronisation, memory, file systems'),
  Subj('gate-dbms', 'gate_cs', 'Databases', 'ER model, relational algebra, SQL, normalisation, transactions'),
  Subj('gate-networks', 'gate_cs', 'Computer Networks', 'Layers, routing, TCP/IP, application protocols'),
  Subj('gate-aptitude', 'gate_cs', 'General Aptitude', 'Verbal, quantitative and analytical reasoning'),
  Subj('da-probability-statistics', 'gate_da', 'Probability and Statistics', 'Distributions, inference, hypothesis testing'),
  Subj('da-linear-algebra', 'gate_da', 'Linear Algebra', 'Vector spaces, eigenvalues, decompositions'),
  Subj('da-calculus-optimization', 'gate_da', 'Calculus and Optimization', 'Gradients, convex optimization'),
  Subj('da-programming-dsa', 'gate_da', 'Programming, Data Structures and Algorithms', 'Python, data structures, algorithm design'),
  Subj('da-dbms-warehousing', 'gate_da', 'Database Management and Warehousing', 'SQL, normalisation, data warehousing'),
  Subj('da-machine-learning', 'gate_da', 'Machine Learning', 'Supervised and unsupervised learning'),
  Subj('da-ai', 'gate_da', 'Artificial Intelligence', 'Search, logic, reasoning under uncertainty'),
  Subj('net-paper-1', 'net', 'UGC NET Paper 1', 'Teaching and research aptitude'),
  Subj('net-paper-2-cs', 'net', 'UGC NET Paper 2: Computer Science', 'Computer science and applications'),
];

const certs = <List<String>>[
  ['Introduction to Cybersecurity', 'Cisco Networking Academy · Jul 2026'],
  ['Deloitte Australia Data Analytics Job Simulation', 'Forage · Sep 2025'],
  ['Introduction to Data Science Job Simulation', 'Commonwealth Bank (Forage) · Aug 2025'],
  ['Data Visualization: Empowering Business with Effective Insights', 'Forage · Aug 2025'],
  ['Internship certificate: Data Science with Python', 'Maincrafts Technology · Dec 2025'],
  ['SQL Programming', 'LinkedIn · Oct 2021'],
  ['Online Quiz on Programming', 'K.S. Rangasamy College of Arts and Science · Jun 2021'],
  ['National Cadet Corps certificate', 'Ministry of Defence, India · 2017'],
];

const projects = <List<String>>[
  ['Algorithms-lab', '16 Python experiments from the Computability and Complexity of Algorithms lab, with the lab file and complexity notes.', 'Python'],
  ['Data-analytics-project', 'Seattle weather analysis: Pandas, statistics and hypothesis testing in a Jupyter notebook.', 'Python'],
  ['AI-ML-Journey', 'Learning roadmap from prerequisites to real-world AI/ML projects: Python, Math and ML.', 'Learning'],
  ['Cyber-Security', 'Journey of cyber security, learning in public.', 'Learning'],
  ['Taskmanager', 'Productivity and task manager app built with Flutter.', 'Flutter'],
  ['IMG_SCANNER-Collegeproject', 'Image scanning and enhancement app built with Flutter (college project).', 'Flutter'],
  ['Flutter-Development-Assignment', 'MyInfo profile app built with Flutter and GetX state management.', 'Flutter'],
  ['Object-detector', 'Flutter object detection app using the camera and TensorFlow Lite.', 'Flutter'],
  ['saas-Landing-Page', 'Responsive SaaS landing page in HTML and CSS.', 'Web'],
  ['UI-UX-Designe-NexoralandingPage', 'UI/UX design of the Nexora landing page.', 'Design'],
  ['Basti-ki-Pathshala', 'Social-impact web platform.', 'Web'],
];

const papers = <String>[
  'Faria-e-Castro, M. and Leibovici, F. (2024). Artificial Intelligence and Inflation Forecasts. Federal Reserve Bank of St. Louis Review, 106(12).',
  'Alam, M. J., Boyle, S., Li, H. and Sekhposyan, T. (2026). ChatMacro: Evaluating Inflation Forecasts of Generative AI.',
  'Mohan, R., Hasan, S., Roy, S., Sarkar, S. and John, J. (2025). Predicting CPI Inflation in India: Combining Forecasts from a Suite of Statistical and Machine Learning Models. RBI Bulletin, June 2025.',
  'Singh, N. and Bhoi, B. B. (2022). Inflation Forecasting in India: Are Machine Learning Techniques Useful? RBI Occasional Papers, 43(2).',
  'Jose, J., Shekhar, H., Kundu, S., Kishore, V. and Bhoi, B. B. (2021). Alternative Inflation Forecasting Models for India: What Performs Better in Practice? RBI Occasional Papers, 42(1).',
  'John, J., Singh, S. and Kapur, M. (2020). Inflation Forecast Combinations: The Indian Experience. RBI Working Paper 11/2020.',
];

const newsletter = <List<String>>[
  ['Does yesterday\'s rain predict tomorrow\'s?', 'Four years of Seattle weather, analysed in Python.', 'https://www.linkedin.com/pulse/does-yesterdays-rain-predict-tomorrows-what-4-years-seattle-awasthi--lzksc/'],
  ['Matplotlib: data visualization', 'Charts, histograms, scatter plots and subplots.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-matplotlib-data-visualization-charts-awasthi--0jhwc/'],
  ['Pandas: DataFrames and cleaning', 'Filtering, GroupBy, merging and preparation.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-pandas-dataframes-data-cleaning-groupby-awasthi--z6fkc/'],
  ['NumPy day 11: math, NaN and saving arrays', 'Mathematical operations, statistics, broadcasting.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-11-numpy-mathematical-nan-saving-awasthi--sejgc/'],
  ['NumPy day 10: indexing and slicing', 'Indexing, reshaping, stacking and splitting.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-10-numpy-array-indexing-slicing-awasthi--jfhsc/'],
  ['NumPy day 9: basics and array creation', 'Getting started with arrays.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-9-numpy-basics-array-creation-awasthi--entic/'],
  ['Day 8: exception handling in Python', 'try, except and custom errors.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-8-exception-handling-python-sundram-awasthi--qltcc/'],
  ['Day 7: basic OOP in Python', 'Classes, objects and inheritance.', 'https://www.linkedin.com/pulse/ai-ml-prerequisites-day-7-basic-oops-python-final-sundram-awasthi--vedbc/'],
];

const videos = <List<String>>[
  ['Z5UhGqmyXJQ', 'Python: slicing, string functions and conditional statements'],
  ['7DGdJIzXbdY', 'Python: input, type conversion, type casting and indexing'],
  ['Y3HrYbcDPJE', 'Python basic to advanced: lecture 1'],
  ['VZ0lwC7tRk4', 'Day 1: simplification, approximation and number series'],
  ['20pXmFAUy8Y', 'Calculate squares within seconds: part 2'],
  ['sSftLr8LguQ', 'Calculate squares and multiplication within seconds: part 1'],
  ['i0EL1uu05yI', 'Fast calculation using the base approach'],
  ['hYtQvXO5ZCU', 'Techniques used with traditional data in data science, and data types'],
  ['U8WRpaJwUDQ', 'What is data science? Data, team, business and processes'],
  ['h-O1eG6nUgg', 'Journey of data science: introduction'],
  ['Z5mZcPe7s8s', 'Salient features of the Indian Constitution'],
  ['Hg6f42GvEPU', 'Functions of the RBI'],
  ['4K1vTSK7c1Y', 'Monetary Policy Committee (RBI)'],
  ['yF6xJOnVSX8', 'Reserve Bank of India (economy)'],
  ['N__eCMSBplQ', 'Introduction: course for civil aspirants'],
];
