import 'dart:math';
import 'model.dart';

/// One made-up athlete of a career: who they are and how they look.
typedef Athlete = ({String name, String nation, Look look});

/// How the names of a family line are put together.
enum _Order { familyFirst, givenFirst }

/// The names of one family line, for men and women.
class _Names {
  const _Names(
    this.family,
    this.men,
    this.women, {
    this.order = _Order.givenFirst,
    this.middleMen = '',
    this.middleWomen = '',
    this.middle = 0,
    this.second = 0,
  });
  final String family, men, women, middleMen, middleWomen;
  final _Order order;

  /// Out of a hundred, how many carry a middle name, and how many a second
  /// family name.
  final int middle, second;

  String make(Random dice, {required bool woman}) {
    String one(String from) {
      final all = from.split(' ');
      return all[dice.nextInt(all.length)].replaceAll('_', ' ');
    }

    final given = one(woman ? women : men), home = one(family);
    final between = woman ? middleWomen : middleMen;
    final mid = between.isNotEmpty && dice.nextInt(100) < middle
        ? one(between)
        : null;
    if (order == _Order.familyFirst) {
      return [home, ?mid, given].join(' ');
    }
    final also = second > 0 && dice.nextInt(100) < second ? one(family) : null;
    return [
      given,
      ?mid,
      if (also != null && also != home) also,
      home,
    ].join(' ');
  }
}

// Every pool is of ordinary first and family names, mixed by chance. Names
// that the chance would turn into those of a real player are in [_real].
const _viet = _Names(
  'Nguyễn Nguyễn Nguyễn Trần Trần Lê Lê Phạm Phạm Hoàng Huỳnh Phan Vũ Võ Đặng Bùi Đỗ Hồ Ngô Dương Lý Đinh Trịnh Mai Lương Tạ Cao Châu Thái Tô Đoàn Hà Lâm Quách Kiều Từ',
  'An Anh Bách Bảo Bình Công Cường Đạt Đăng Đức Dũng Duy Giang Hải Hào Hiếu Hoàng Hùng Huy Khang Khánh Khoa Khôi Kiên Lâm Lộc Luân Minh Nam Nghĩa Nhân Nhật Phong Phú Phúc Quân Quang Quốc Sang Sơn Tài Tâm Tân Thắng Thành Thiện Thịnh Toàn Trí Trung Tú Tuấn Tùng Việt Vinh Vũ',
  'An Anh Ánh Bích Châu Chi Diễm Diệp Dung Giang Hà Hân Hằng Hạnh Hiền Hoa Hoài Hồng Huyền Hương Khuê Lam Lan Linh Loan Ly Mai Minh My Nga Ngân Ngọc Nguyệt Nhi Như Nhung Oanh Phương Quỳnh Tâm Thảo Thơ Thư Thủy Tiên Trà Trâm Trang Trinh Trúc Tú Uyên Vân Vy Xuân Yến',
  order: _Order.familyFirst,
  middleMen:
      'Văn Hữu Đức Minh Quang Gia Anh Hoàng Quốc Thanh Tuấn Ngọc Xuân Trọng Thế Bá Đình Công Nhật Thiên',
  middleWomen:
      'Thị Ngọc Thu Thanh Minh Phương Bảo Khánh Hoài Kim Diệu Mỹ Hồng Thùy Tường Quỳnh Cẩm Bích Như Ánh',
  middle: 86,
);
const _chinese = _Names(
  'Wang Li Zhang Liu Chen Yang Huang Zhao Wu Zhou Xu Sun Ma Zhu Hu Guo He Lin Gao Luo Zheng Liang Xie Song Tang Deng Han Feng Cao Peng Zeng Xiao Tian Dong Pan Yuan Cai Jiang Yu Du Ye Cheng Wei Su Lu Ding Ren Shen Yao Cui Zhong Tan Fan Jin Shi Liao Jia Xia Fu Fang Zou',
  'Haoran Zihan Yichen Junjie Wenbo Tianyu Mingze Jiahao Zhiyuan Bowen Haoyu Ruilin Chengyu Weijie Kaiwen Jianhua Guangyu Zhenhai Lei Peng Qiang Bin Hao Jun Yong Kai Xin Zixuan Yifan Siyuan Yuxuan Dawei Guodong Hongwei Shaohua Tianhao Xiaofeng Zeyu Yunfei Anqi Chaoyang Shuo Rui Heng Bolin',
  'Yutong Xinyi Zihan Jiayi Meilin Xiaoyan Yuxin Ruoxi Shihan Mengjie Yanan Qiuyue Lihua Jing Min Fang Yan Ting Na Xue Jingyi Wanting Siqi Yawen Huimin Xiaomei Lanying Yilin Keying Ziyi Yingying Peishan Tingting Rongrong Shuyi Anran Chunhua Hanyu Luyao Nianzhen Yue Qian Lan Zhenzhen',
  order: _Order.familyFirst,
);
const _korean = _Names(
  'Kim Kim Kim Lee Lee Park Park Choi Jung Kang Cho Yoon Jang Lim Han Oh Seo Shin Kwon Hwang Song Yoo Hong Ahn Jeon Ko Moon Yang Son Bae Baek Heo Nam Sim Noh Ha Kwak Sung Cha Joo Woo Min Ryu Na Jin Ji Eom Chae Bang',
  'Minjun Seojun Doyun Jiho Junseo Hajun Yejun Siwoo Jihoon Gunwoo Woojin Hyunwoo Sunwoo Jaewon Taemin Dohyun Seungmin Jinwoo Kyungho Sangwoo Byungchul Donghyun Inho Jaeho Minseok Youngjae Taeyang Geonho Sungjin Hyunseok Kihoon Chanwoo Junyoung Seunghwan Eunwoo Yoonsung Dongjin Haejoon Wonjae Sihyun',
  'Seoyeon Minseo Jiwoo Haeun Soyul Yujin Sohee Jimin Chaewon Dahye Eunji Hyejin Yerin Nayeon Suji Gaeun Seoyoon Arin Hayoon Jisoo Yeji Boram Mirae Sunhee Daeun Minji Seulgi Hyerin Eunbi Yuna Sojin Jiyeon Bomi Heejin Kyungmi Areum Subin Chaeyoung Nari Dain',
  order: _Order.familyFirst,
);
const _japanese = _Names(
  'Sato Suzuki Takahashi Tanaka Watanabe Ito Nakamura Kobayashi Yoshida Yamada Sasaki Matsumoto Inoue Kimura Hayashi Shimizu Saito Mori Abe Ikeda Hashimoto Ishikawa Ogawa Goto Okada Hasegawa Murakami Kondo Ishii Sakamoto Endo Aoki Fujii Nishimura Fukuda Miura Takeuchi Nakajima Ueda Harada Nakagawa Kaneko Ono Tamura Wada Kawasaki Hirano Sugiyama Kuroda Shibata Matsuda Otsuka Maruyama Imai Takagi Sakai Yokoyama Miyazaki Uchida Arai',
  'Haruto Yuto Sota Yuki Hayato Ryota Kaito Daiki Takumi Shota Riku Kenta Tsubasa Naoki Yusuke Ren Keita Hiroki Kazuki Tomoya Sho Ryo Daichi Koki Masato Shun Taiga Itsuki Yamato Hinata Kosuke Ryusei Satoshi Takeshi Makoto Jun Akira Shinji Tetsuya Hideo',
  'Yui Aoi Hina Sakura Rin Mio Yuna Akari Haruka Miyu Kanon Nanami Saki Misaki Ayaka Moe Natsuki Riko Honoka Kaho Mizuki Asuka Chihiro Erika Kana Mai Shiori Yuka Rena Hitomi Koharu Airi Emi Fumika Kaori Mayu Nozomi Reina Sayaka Tomoko',
);
const _malay = _Names(
  'Abdullah Ismail Rahman Ibrahim Hassan Yusof Othman Ahmad Hamid Razak Zainal Salleh Karim Jaafar Mansor Bakar Latif Aziz Daud Halim Osman Ramli Sulaiman Yahya Zakaria Idris Musa Nordin Rashid Samad',
  'Aiman Amirul Hakim Danish Haziq Irfan Syafiq Faris Hafiz Farhan Azlan Nazri Khairul Luqman Zulkifli Adam Ikhwan Firdaus Shahrul Izzat Ridhwan Anuar Fikri Hazim Naufal Asyraf Zikri Imran Aqil Rafiq',
  'Nur_Aisyah Siti_Hajar Aina Balqis Farah Nadia Izzati Sofea Amirah Hidayah Liyana Syahira Alya Maisarah Nurin Puteri_Zara Anis Batrisyia Dalila Fatin Husna Iman Khadijah Najwa Qistina Raihana Suraya Wardah Yasmin Zulaikha',
);
const _indonesian = _Names(
  'Pratama Saputra Wijaya Santoso Kusuma Nugroho Setiawan Hidayat Permana Siregar Nasution Simanjuntak Wibowo Gunawan Suryadi Firmansyah Ramadhan Maulana Hartono Susanto Kurniawan Mahendra Lubis Sitompul Hutapea Prasetyo Utomo Syahputra Halim Tanjung Rahardjo Wicaksono Adiputra Sinaga Purnomo Hakim Budiman Irawan Laksana Manurung',
  'Agus Aditya Andika Arif Bagas Bayu Budi Cahyo Dani Dimas Eko Fajar Galih Hendra Indra Iqbal Joko Kevin Krisna Lukman Made Mahesa Nanda Oka Putu Rafi Rangga Reza Rian Rizky Satria Surya Teguh Tio Wahyu Wayan Yoga Yudha Zaki Ketut',
  'Ayu Annisa Bella Citra Dewi Dian Eka Fitri Gita Hana Indah Intan Kartika Kirana Laras Lestari Maya Mega Melati Nadya Ni_Made Nia Novi Putri Rani Ratna Rina Sari Sekar Sinta Siska Tiara Tri Utami Vina Wulan Yuliana Zahra Ni_Luh Anggun',
);
const _chineseAbroad = _Names(
  'Tan Lim Lee Ng Ong Wong Goh Chua Chan Koh Teo Ang Yeo Tay Ho Low Toh Sim Chong Chia Lau Cheah Ooi Khoo Foo Yap Liew Soh Gan Kok Loh Teh Chew Yong Tee Hoo',
  'Wei_Ming Jun_Hao Kah_Seng Zhi_Hong Chee_Keong Jia_Hao Kok_Wai Boon_Huat Yi_Xiang Wen_Jie Kai_Xiang Tze_Yong Jin_Yang Hong_Yi Wai_Hoe Shun_Yao Ze_Kai Ming_Hui Jian_Wen Teck_Soon Yee_Han Zhen_Yu Kean_Hock Sheng_Hao Yong_Kang Chun_Wah Yew_Sin Han_Ze Jie_Ren Keat_Seng',
  'Mei_Ling Xin_Yi Hui_Min Jia_Wen Pei_Shan Siew_Ling Yee_Ting Li_Ying Shu_Fen Wan_Yi Jia_Yi Sze_Min Hui_Ying Kar_Yan Mun_Yee Yi_Xuan Pei_Yee Xiao_Hui Zi_Qing Ee_Wei Su_Ann Chai_Yee Kai_Ling Yen_Nee Bee_Hoon Shin_Yee Qian_Hui Wen_Xin Li_Anne Ai_Lin',
  order: _Order.familyFirst,
);
const _indian = _Names(
  'Sharma Verma Gupta Patel Reddy Rao Nair Menon Iyer Singh Chauhan Joshi Desai Mehta Shah Banerjee Mukherjee Ghosh Chatterjee Bose Pillai Naidu Kulkarni Deshmukh Patil Jadhav Yadav Mishra Pandey Tiwari Saxena Kapoor Malhotra Khanna Bhatia Chopra Agarwal Bansal Thakur Rathore Hegde Shetty Kamath Bhat Gowda Krishnan Subramanian Varma Dutta Barua',
  'Aarav Aditya Akash Aman Amit Anand Arjun Ashwin Bharat Chetan Deepak Dhruv Gaurav Harsh Ishaan Karan Kartik Kunal Manish Mihir Mohit Naveen Neeraj Nikhil Parth Pranav Prateek Rahul Rajat Rohan Rohit Sahil Sameer Sandeep Shubham Siddharth Suresh Tarun Varun Vikram Vinay Vivek Yash',
  'Aditi Ananya Anjali Anushka Bhavna Deepika Diya Divya Gauri Isha Ishita Kavya Kriti Lavanya Madhuri Mansi Megha Nandini Neha Nidhi Nisha Pallavi Pooja Prachi Priyanka Radhika Ritika Rupa Sakshi Sanya Shreya Shruti Simran Sneha Swati Tanvi Trisha Uma Vaishnavi Vidya Zoya',
);
const _danish = _Names(
  'Jensen Nielsen Hansen Pedersen Andersen Christensen Larsen Sørensen Rasmussen Jørgensen Petersen Madsen Kristensen Olsen Thomsen Poulsen Johansen Knudsen Mortensen Møller Jakobsen Lund Holm Schmidt Eriksen Kjær Clausen Simonsen Svendsen Andreasen Laursen Bach Skov Dahl Nørgaard Vestergaard Lauridsen Bertelsen Frandsen Mikkelsen Winther Bruun Krogh Friis Hald Ravn Toft Østergaard',
  'Magnus Frederik Mathias Oliver Rasmus Kasper Jonas Mikkel Sebastian Tobias Christian Nikolaj Simon Anton August Emil Jeppe Lasse Malthe Mads Oscar Peter Philip Søren Thomas Valdemar William Andreas Bertil Carl Daniel Esben Gustav Henrik Jesper Kristian Lukas Morten Niklas Anders Steffen Troels',
  'Anna Astrid Camilla Caroline Cecilie Clara Ditte Emilie Emma Freja Frida Ida Ingrid Johanne Josefine Julie Karoline Katrine Kirstine Laura Lærke Line Maja Maria Mathilde Mette Nanna Nora Pernille Rikke Sara Signe Simone Sofie Stine Thea Tilde Trine Victoria Ane Birgitte Gry',
);
const _french = _Names(
  'Martin Bernard Dubois Thomas Robert Richard Petit Durand Leroy Moreau Simon Laurent Lefebvre Michel Garcia David Bertrand Roux Vincent Fournier Morel Girard André Mercier Dupont Lambert Bonnet François Martinez Legrand Garnier Faure Rousseau Blanc Guérin Muller Henry Roussel Nicolas Perrin Morin Mathieu Clément Gauthier Dumont Lopez Fontaine Chevalier Robin Masson',
  'Antoine Arthur Baptiste Bastien Benjamin Clément Corentin Damien Enzo Étienne Florian Gabriel Guillaume Hugo Jérémy Julien Kylian Léo Loïc Louis Lucas Mathis Maxime Nathan Nicolas Olivier Paul Pierre Quentin Raphaël Rémi Romain Sacha Simon Théo Thibault Thomas Tristan Valentin Victor Yann',
  'Adèle Agathe Alice Amandine Anaïs Aurélie Camille Capucine Charlotte Chloé Clara Claire Élodie Élise Emma Eva Gabrielle Inès Jade Jeanne Juliette Justine Léa Léna Louise Lucie Manon Margaux Marie Marine Mathilde Maëlle Noémie Océane Pauline Romane Sarah Solène Sophie Zoé',
);
const _frenchAfrican = _Names(
  'Diallo Traoré Koné Camara Coulibaly Touré Diarra Sissoko Keita Cissé Ndiaye Sow Fofana Sylla Bah Mbaye Diop Faye Gueye Sarr Kouassi Mendy Nkunku Mbemba Ouattara Doucouré Dembélé Samba Zongo Tchamba',
  'Moussa Ibrahim Ousmane Mamadou Alassane Boubacar Yaya Abdou Souleymane Lamine Issa Kévin Jordan Steven Axel Teddy Christopher Bryan Yoann Loïc Jérémy Marvin Dylan Anthony Malik Karim',
  'Aïssatou Fatou Awa Mariam Aminata Khady Kadiatou Aya Maïmouna Oumou Coumba Ramata Sira Nadia Laura Mélissa Cindy Grace Naomi Noémie Divine Célia Maéva Inès Tiffany Jessica',
);
const _arab = _Names(
  'Haddad Khoury Benali Mansour Amrani Saidi Hamdi Cherif Belkacem Ziani Farouk Nasser Karam Rahimi Hosseini Karimi Yilmaz Demir Kaya Aydin Bouazza Tahiri Jabbar Sabri Malouf',
  'Adam Amine Anis Bilal Elias Farid Hamza Idris Ilyas Karim Khalil Mehdi Nabil Omar Rachid Rayan Samir Sofiane Tarek Walid Yassine Younes Zayd Emre Can',
  'Amina Assia Dounia Farah Hanan Imane Inaya Kenza Layla Leïla Lina Malak Meryem Nour Rania Salma Samira Selma Sonia Yasmine Yousra Zahra Elif Aylin Dalia',
);
const _british = _Names(
  'Smith Jones Williams Brown Wilson Taylor Anderson Thompson Walker Harris White Robinson Kelly Clarke Mitchell Campbell Roberts Murphy Edwards Turner Collins Cooper Morris Watson Hughes Bennett Gallagher Fraser Hamilton Marshall Barker Fletcher Sullivan Doyle Griffiths Harvey Lawson Pearce Reynolds Sutherland Whitfield Ashton Callaghan Donovan Ellery Fairfax Hargreaves Kingsley Maddox Oakley',
  'Jack Oliver William Thomas James Lachlan Cooper Ethan Lucas Joshua Riley Samuel Max Harrison Angus Blake Callum Connor Darcy Declan Finn Flynn Hamish Harry Hayden Henry Hunter Isaac Jackson Jarrod Jasper Kieran Luke Mitchell Nathan Patrick Ryan Toby Tyler Zac',
  'Charlotte Olivia Amelia Isla Mia Ava Grace Matilda Sophie Chloe Zoe Rosie Emily Georgia Hannah Holly Imogen Jasmine Jessica Kate Lauren Lucy Madeleine Maddison Molly Niamh Paige Phoebe Poppy Rachel Sienna Stella Tahlia Tessa Bridget Claire Eliza Freya Harriet Bonnie',
);
const _brazilian = _Names(
  'Silva Santos Oliveira Souza Rodrigues Ferreira Alves Pereira Lima Gomes Costa Ribeiro Martins Carvalho Almeida Lopes Soares Fernandes Vieira Barbosa Rocha Dias Nascimento Andrade Moreira Nunes Marques Machado Mendes Freitas Cardoso Ramos Gonçalves Santana Teixeira Araújo Pinto Moura Cavalcanti Monteiro Batista Campos Peixoto Rezende Farias Siqueira Brandão Queiroz Xavier Tavares',
  'João Pedro Lucas Gabriel Matheus Rafael Gustavo Felipe Bruno Thiago Vinícius Leonardo Eduardo Guilherme Diego Rodrigo André Caio Daniel Davi Enzo Fábio Fernando Henrique Igor Jonathan José_Carlos Júlio Leandro Luan Luiz Marcelo Murilo Otávio Paulo Renan Ricardo Samuel Vítor Wesley',
  'Ana_Clara Beatriz Júlia Larissa Mariana Camila Letícia Amanda Bruna Gabriela Fernanda Isabela Rafaela Luana Carolina Jéssica Juliana Bianca Débora Eduarda Elisa Emanuelle Flávia Giovanna Helena Heloísa Lívia Lorena Manuela Mirela Natália Patrícia Priscila Raquel Renata Sabrina Tainá Tatiane Vitória Yasmin',
  second: 30,
);
const _japaneseBrazilian = _Names(
  'Yamamoto Tanaka Nakamura Oshiro Kobayashi Matsuda Hayashi Shimabukuro Arakaki Higa Takahashi Uehara Miyashiro Kanashiro Nishida',
  'Lucas Rafael Bruno Felipe Rodrigo Daniel Gustavo Eduardo Kenji Hideki Fábio Marcelo Renato Henrique André',
  'Juliana Camila Bruna Larissa Mariana Sayuri Harumi Patrícia Amanda Letícia Naomi Érica Fernanda Akemi Bianca',
);
const _nigerian = _Names(
  'Adeyemi Okafor Okonkwo Eze Nwosu Adebayo Ogunleye Balogun Ibrahim Abubakar Bello Musa Okoye Obi Chukwu Nnamdi Afolabi Olawale Oyelaran Akande Onyeka Uche Danjuma Yusuf Garba Lawal Sani Okoro Umeh Igwe Ekwueme Onuoha Ajayi Ogundipe Fashola Olatunji Akintola Aliyu Mohammed Usman Effiong Bassey Etim Ikpeme Osagie Aigbe Ehigie Omoregie Oduya Anyanwu',
  'Adewale Ayodeji Babatunde Chidi Chinedu Chukwuma Damilola Ebuka Emeka Femi Gbenga Ifeanyi Ikenna Jide Kayode Kelechi Kunle Lekan Musa Nnamdi Obinna Olamide Olumide Segun Sunday Tobi Tunde Uchenna Victor Wale Yakubu Abdulrahman Aminu Bashir Daniel Emmanuel Ezekiel Godwin Osaze Samuel',
  'Abimbola Adaeze Aisha Amaka Amara Ayomide Blessing Bukola Chiamaka Chidinma Chioma Damilola Ebere Esther Faith Folake Funmilayo Grace Halima Hauwa Ifeoma Ijeoma Joy Kemi Mercy Ngozi Nkechi Nneka Olamide Oluchi Omotola Patience Rahmat Simisola Temitope Titilayo Uju Yetunde Zainab Peace',
);
const _caribbean = _Names(
  'Louis-Marie Beauvoir Désiré Cyrille Célestin Alexandre Jean-Baptiste Baptistine Rosemond Marcellin Edmond Théodore Augustin Lubin Pancrate Valmorin Montout Gustarimac Lacroix Narcisse',
  'Kévin Jordan Steeve Dimitri Mickaël Ludovic Yannick Grégory Willy Teddy Fabrice Loïc Rudy Jimmy Cédric Warren',
  'Maéva Mélissa Cindy Laura Tatiana Jennifer Ludivine Mégane Anaïs Coralie Priscilla Estelle Audrey Vanessa Murielle Shana',
);

const _thaiNames = _Names(
  'Saetang Srisuk Chaiyasit Boonmee Thongchai Wongsakul Rattana Kittisak Suwan Phromma Jaidee Somboon Charoen Intanon Sukjai Panyawong Kaewta Ratchada',
  'Anan Arthit Chai Decha Kittipong Krit Narong Niran Nattapong Pakorn Prasert Sakda Somchai Surachai Tanawat Thanakorn Wichai Worawut',
  'Achara Anong Busaba Chanida Kanya Lawan Malee Nattaya Nong Orawan Pimchanok Ploy Pornthip Siriporn Suda Sunisa Waan Wipa',
);
const _khmerLao = _Names(
  'Sok Chea Keo Chan Phan Sao Vong Khamphoui Sisavath Phommasan Inthavong Meas Nhem Prak Sam Souvanna Oum Ouk',
  'Bounmy Dara Khamla Phoumi Rithy Samnang Sokha Somphone Sovann Thavone Veasna Vibol Visal Vuthy Borey Kosal',
  'Bopha Chanthou Davy Kalyan Khamsy Leakhena Mony Noy Phalla Pisey Sophea Sreymom Thida Vanna Viengkham Channary',
  order: _Order.familyFirst,
);
const _burmese = _Names(
  'Aung Min Htun Zaw Soe Kyaw Oo Naing Lwin Thein Myint Soe Hlaing Maung Tun Khin',
  'Aye_Ko Kyaw_Zin Min_Thu Nay_Lin Phyo_Wai Pyae Thura Wai_Yan Ye_Htet Zin_Ko Zeya Hein_Htet Aung_Myo Ko_Ko',
  'Aye_Aye Ei_Phyu Hnin May_Thu Mya Nandar Phyu_Phyu Sandar Su_Su Thandar Thiri Yadanar Zin_Mar Khin_Lay',
);
const _filipino = _Names(
  'Reyes Santos Cruz Bautista Ocampo Garcia Mendoza Torres Castillo Flores Villanueva Ramos Aquino Navarro Salazar Mercado Dizon Manalo Magsaysay Dimaculangan',
  'Andres Angelo Carlo Christian Emilio Ernesto Francis Gabriel Jerome Joaquin Jomar Joshua Marco Miguel Noel Paolo Ramon Rico Rodel Vicente',
  'Althea Andrea Angelica Bea Carmela Cristina Divina Erika Gina Jasmine Jocelyn Kristine Lea Ligaya Maricel Mayumi Nicole Rowena Tala Trisha',
);
const _steppe = _Names(
  'Batbayar Ganbold Dorj Bold Enkhbat Tumur Akhmetov Nurlanov Ospanov Sadykov Bekov Asanov Kasymov Iskakov Yusupov Karimov Rakhimov Umarov Saidov Nazarov',
  'Temur Timur Arman Askar Aziz Bakyt Bekzat Daniyar Erlan Farrukh Ganbaatar Jasur Marat Nurlan Otabek Rustam Sanzhar Tulga Zafar Altan',
  'Aigerim Ainur Aliya Altantsetseg Asel Dilnoza Dinara Gulnara Kamila Madina Malika Nargiza Nomin Saule Sayora Solongo Zarina Oyuna Zhanar Shahlo',
);
const _desi = _Names(
  'Rahman Hossain Ahmed Khan Malik Chowdhury Iqbal Qureshi Siddiqui Hussain Shrestha Thapa Gurung Perera Fernando Silva Jayasinghe Bandara Islam Akhtar',
  'Adnan Ali Asif Bilal Faisal Fahim Hamza Imran Kamal Nabil Nadeem Omar Rashid Saad Salman Shahid Tariq Usman Yasir Zain',
  'Amina Ayesha Fariha Fatima Hina Maryam Nadia Nasreen Noor Rabia Sadia Saima Sana Shazia Sumaiya Tasnim Zara Zainab Rukhsana Mehreen',
);
const _nepali = _Names(
  'Shrestha Thapa Gurung Tamang Rai Magar Adhikari Karki Bhandari Basnet Lama Khadka Poudel Maharjan Dorji Wangchuk',
  'Anil Bikash Bishal Dipesh Kiran Milan Nabin Prakash Rajan Ramesh Roshan Sagar Sandesh Sujan Suman Tashi',
  'Anita Asmita Binita Gita Kabita Laxmi Manisha Nirmala Pema Prativa Rekha Sabina Sarita Srijana Sunita Dechen',
);
const _lankan = _Names(
  'Perera Fernando Silva Jayasinghe Bandara Wickramasinghe Gunawardena Rathnayake Dissanayake Herath Senanayake Ranasinghe Weerasinghe Ekanayake Karunaratne Mendis',
  'Ashan Chamara Dilshan Dinesh Isuru Kasun Lahiru Lasith Nuwan Pasindu Ruwan Sachith Sahan Tharindu Thilina Udara',
  'Anusha Chamari Dilani Dinithi Hansika Ishara Kumari Madhavi Malsha Nadeesha Nimali Sachini Sanduni Shanika Tharushi Upeksha',
);
const _gulf = _Names(
  'Haddad Khalil Mansour Nasser Qasim Rashid Saleh Shammari Tamimi Zahrani Harbi Otaibi Najjar Hamdan Farah Awad Sabbagh Karam Jaber Fawzi',
  'Abdullah Ahmed Ali Faisal Fahad Hamad Hassan Ibrahim Jassim Khaled Majid Mohammed Mustafa Nasser Omar Saeed Salem Tariq Yousef Ziad',
  'Aisha Amal Dana Fatima Hala Huda Layan Leen Maha Mariam Mona Nada Noura Rasha Reem Salma Sara Shaikha Yara Zainab',
);
const _maghrebi = _Names(
  'Benali Bouzid Cherif Haddad Amrani Alaoui Tazi Berrada Bennani Trabelsi Gharbi Jaziri Mansouri Zidane Saidi Hamdi Brahimi Khelifi Rahmani Ziani',
  'Amine Anis Bilal Hamza Idriss Ilyas Karim Khalil Mehdi Mounir Nabil Rachid Rayan Samir Sofiane Tarek Walid Yassine Younes Zakaria',
  'Amina Asma Chaima Dounia Fatma Hajar Hanane Imane Khadija Kenza Lamia Latifa Meryem Nadia Rim Salma Samira Siham Yasmine Zineb',
);
const _persian = _Names(
  'Ahmadi Hosseini Karimi Mohammadi Rezaei Moradi Jafari Rahimi Ebrahimi Kazemi Sharifi Najafi Bahrami Sadeghi Ghorbani Norouzi Azizi Shirazi',
  'Ali Amir Arash Babak Behnam Dariush Farhad Hamid Hossein Kian Mehdi Navid Omid Reza Saeed Shahin Siavash Vahid',
  'Azadeh Bahar Elham Fatemeh Golnaz Laleh Leila Maryam Mina Nasrin Negar Niloufar Parisa Roya Sahar Shirin Yasaman Zahra',
);
const _turkish = _Names(
  'Yılmaz Kaya Demir Şahin Çelik Yıldız Aydın Öztürk Arslan Doğan Kılıç Aslan Çetin Kara Koç Kurt Özdemir Polat',
  'Ahmet Ali Barış Berk Burak Can Cem Deniz Emir Emre Kerem Mehmet Mert Murat Onur Ozan Serkan Yusuf',
  'Aslı Ayşe Aylin Büşra Ceren Derya Ebru Ece Elif Esra Gizem İrem Melis Merve Nehir Selin Sude Zeynep',
);
const _caucasian = _Names(
  'Aliyev Mammadov Hasanov Petrosyan Hakobyan Grigoryan Sargsyan Beridze Kapanadze Lomidze Gelashvili Maisuradze Huseynov Harutyunyan Kvaratskhava Guliyev',
  'Armen Artur Davit Elvin Emil Giorgi Hayk Irakli Karen Levan Nika Orkhan Rashad Tigran Tural Zaza',
  'Ana Ani Aysel Gayane Gunel Leyla Lilit Mariam Nana Narine Nigar Nino Salome Sevda Tamar Tekla',
);
const _greek = _Names(
  'Papadopoulos Georgiou Dimitriou Nikolaou Ioannou Vlachos Karagiannis Makris Christou Pappas Antoniou Konstantinou Petrou Alexiou Angelidis Kyriakou',
  'Alexandros Andreas Christos Dimitris Giorgos Ioannis Kostas Manolis Michalis Nikos Panos Petros Spyros Stavros Thanos Vasilis',
  'Anna Despina Eleni Eirini Fotini Georgia Ioanna Katerina Kalliopi Maria Marina Niki Sofia Stella Vasiliki Zoi',
);
const _albanian = _Names(
  'Hoxha Shehu Krasniqi Gashi Berisha Dervishi Kelmendi Rama Leka Prifti Marku Gjoka Bytyqi Morina',
  'Altin Arben Ardit Besnik Blerim Dritan Endrit Erion Flamur Gent Ilir Liridon Luan Valon',
  'Albana Arta Besa Blerta Drita Elira Era Fjolla Ilda Jeta Liridona Mirela Teuta Vjosa',
);
const _swedish = _Names(
  'Andersson Johansson Karlsson Nilsson Eriksson Larsson Olsson Persson Svensson Gustafsson Lindberg Lindqvist Bergström Sandberg Nyström Holmgren Ekström Sjöberg',
  'Albin Anton Axel Elias Emil Filip Gustav Hugo Isak Johan Karl Linus Ludvig Nils Oskar Olle Sven Viktor',
  'Agnes Alva Astrid Ebba Elin Elsa Emma Frida Hanna Ida Ingrid Klara Linnea Maja Matilda Moa Saga Wilma',
);
const _norwegian = _Names(
  'Hansen Johansen Olsen Larsen Berg Haugen Hagen Solberg Bakken Lie Strand Moen Dahl Lund Eide Nygård Fjeld Myhre',
  'Aksel Anders Eirik Espen Fredrik Gard Håkon Henrik Jonas Kristoffer Lars Magnus Ola Sander Sindre Sondre Tobias Vegard',
  'Andrea Aurora Eline Frøya Guro Hedda Ingeborg Kaja Kari Marte Nora Oda Silje Solveig Synne Thea Tuva',
);
const _icelandic = _Names(
  'Jónsson Sigurðsson Gunnarsson Ólafsson Einarsson Magnússon Stefánsson Björnsson Árnason Helgason Pálsson Ragnarsson Kristjánsson Guðmundsson Jóhannsson Halldórsson',
  'Aron Árni Birkir Bjarki Einar Gunnar Jón Kári Ólafur Ragnar Sindri Þór Baldur Davíð Egill Hlynur Ísak Snorri',
  'Anna Ásta Birta Edda Elín Freyja Guðrún Hekla Katrín Lilja Sigrún Sóley Arna Eva Helga Íris Salka Unnur',
);
const _finnish = _Names(
  'Korhonen Virtanen Mäkinen Nieminen Mäkelä Hämäläinen Laine Heikkinen Koskinen Järvinen Lehtonen Saarinen Salminen Niemi Heinonen Rantanen',
  'Aleksi Antti Eero Eetu Ilkka Jari Juho Kalle Lauri Matti Mika Niko Olli Petri Samuli Ville',
  'Aino Anni Eeva Emilia Helmi Iida Johanna Kaisa Katri Laura Minna Noora Outi Riikka Sanna Venla',
);
const _baltic = _Names(
  'Kask Tamm Saar Mägi Rebane Ozols Kalniņš Bērziņš Liepiņš Krūmiņš Petrauskas Jankauskas Kazlauskas Balčiūnas Butkus Stankevičius',
  'Andris Artūrs Jānis Kristaps Lukas Mantas Marek Martin Matas Mārtiņš Rein Rokas Siim Tanel Toms Tomas',
  'Agne Anete Eglė Elīna Greta Ieva Kadri Katrin Kristīne Laura Liis Līga Monika Rasa Rūta Triin',
);
const _german = _Names(
  'Müller Schmidt Schneider Fischer Weber Meyer Wagner Becker Schulz Hoffmann Koch Bauer Richter Klein Wolf Schröder Neumann Zimmermann Krüger Hartmann Huber Gruber Steiner Keller',
  'Alexander Benedikt Christian David Dominik Fabian Felix Florian Jan Johannes Jonas Julian Kai Leon Lukas Marcel Matthias Moritz Niklas Philipp Sebastian Stefan Tim Tobias',
  'Anja Annika Charlotte Franziska Hannah Helena Isabel Jana Johanna Julia Katharina Kristin Lara Lea Lena Linda Luisa Marie Miriam Nele Paula Sabrina Theresa Vanessa',
);
const _dutch = _Names(
  'de_Jong Jansen de_Vries van_Dijk Bakker Visser Smit Meijer Mulder de_Groot Bos Vos Peters Hendriks Dekker Dijkstra Maes Claes Wouters Peeters',
  'Bram Daan Dirk Floris Gijs Jasper Jelle Jeroen Joris Koen Lars Maarten Niels Pieter Ruben Sander Stijn Thijs Wout Wouter',
  'Anouk Eline Esmee Femke Fleur Ilse Inge Julia Lieke Lotte Maaike Marit Noor Roos Sanne Saskia Sofie Tess Veerle Yara',
);
const _polish = _Names(
  'Kowalski Nowak Wiśniewski Wójcik Kamiński Lewandowicz Zieliński Szymański Woźniak Dąbrowski Kozłowski Mazur Jankowski Krawczyk Piotrowski Grabowski',
  'Adam Bartosz Dawid Filip Jakub Jan Kacper Kamil Krzysztof Maciej Marcin Mateusz Michał Paweł Piotr Szymon',
  'Agata Agnieszka Aleksandra Anna Barbara Ewa Joanna Julia Karolina Katarzyna Magdalena Maja Natalia Ola Weronika Zuzanna',
);
const _czech = _Names(
  'Novák Svoboda Dvořák Černý Procházka Kučera Veselý Horák Němec Pokorný Král Růžička Beneš Kováč Varga Horváth Kováčik Hudák',
  'Adam Daniel Filip Jakub Jan Jiří Josef Karel Lukáš Marek Martin Matěj Michal Ondřej Pavel Petr Tomáš Vojtěch',
  'Alena Aneta Barbora Denisa Eliška Eva Hana Jana Kateřina Klára Lenka Lucie Markéta Michaela Petra Tereza Veronika Zuzana',
);
const _hungarian = _Names(
  'Nagy Kovács Tóth Szabó Horváth Varga Kiss Molnár Németh Farkas Balogh Papp Takács Juhász Lakatos Mészáros',
  'Ádám Attila Balázs Bence Dániel Dávid Gábor Gergő István László Levente Márk Máté Péter Tamás Zoltán',
  'Anna Boglárka Csilla Dóra Emese Eszter Fanni Judit Katalin Kinga Laura Lilla Nóra Petra Réka Zsófia',
);
const _russian = _Names(
  'Ivanov Petrov Smirnov Volkov Sokolov Popov Morozov Kozlov Novikov Fedorov Orlov Zaitsev Belov Makarov Kovalenko Bondarenko Shevchuk Tkachenko Melnyk Kravets',
  'Aleksei Andrei Anton Artem Bogdan Denis Dmytro Egor Ilya Ivan Kirill Maksim Mikhail Nikita Oleg Pavel Roman Sergei Taras Viktor',
  'Alina Anastasia Daria Ekaterina Elena Galina Irina Kateryna Ksenia Larisa Maria Natalia Oksana Olga Polina Sofia Svetlana Tatiana Yana Yulia',
);
const _balkan = _Names(
  'Jovanović Petrović Nikolić Marković Ilić Horvat Babić Marić Novak Kovačević Knežević Popović Stojanović Dimitrov Georgiev Ivanov Hodžić Zupan',
  'Aleksandar Ante Boris Damir Dejan Filip Goran Igor Ivan Luka Marko Mihail Milan Nemanja Nikola Stefan Tomislav Vedran',
  'Ana Biljana Dragana Elena Emina Iva Ivana Jelena Katarina Lana Maja Marija Mila Milica Petra Sanja Tamara Vesna',
);
const _romanian = _Names(
  'Popescu Ionescu Popa Radu Dumitrescu Stoica Stan Munteanu Ciobanu Rusu Moldovan Marin Tudor Dobre Lungu Ceban',
  'Adrian Alexandru Andrei Bogdan Cristian Dan Florin Gabriel Ion Ionuț Marius Mihai Radu Răzvan Ștefan Vlad',
  'Alexandra Alina Ana Andreea Bianca Cristina Daniela Diana Elena Gabriela Ioana Irina Larisa Mihaela Raluca Simona',
);
const _italian = _Names(
  'Rossi Russo Ferrari Esposito Bianchi Romano Colombo Ricci Marino Greco Bruno Gallo Conti De_Luca Costa Giordano Mancini Rizzo Lombardi Moretti',
  'Alessandro Andrea Antonio Davide Edoardo Fabio Federico Filippo Francesco Gabriele Giacomo Leonardo Lorenzo Luca Marco Matteo Nicola Paolo Simone Tommaso',
  'Alessia Alice Anna Beatrice Camilla Chiara Elena Elisa Federica Francesca Giada Giorgia Giulia Ilaria Laura Martina Noemi Sara Silvia Valentina',
);
const _spanish = _Names(
  'García Rodríguez González Fernández López Martínez Sánchez Pérez Gómez Martín Jiménez Ruiz Hernández Díaz Moreno Muñoz Álvarez Romero Alonso Gutiérrez Navarro Torres Domínguez Vargas',
  'Adrián Alejandro Álvaro Andrés Carlos Daniel David Diego Emilio Fernando Gonzalo Hugo Iván Javier Joaquín Jorge José Juan Luis Manuel Mateo Miguel Pablo Sergio',
  'Adriana Alba Alejandra Ana Andrea Camila Carmen Carolina Cristina Daniela Elena Gabriela Inés Irene Isabel Laura Lucía María Marta Natalia Paula Rocío Sofía Valeria',
);
const _hebrew = _Names(
  'Cohen Levi Mizrahi Peretz Biton Dahan Friedman Katz Azulay Malka Shapira Ben_David Gabay Segal Amar Harari',
  'Amit Ariel Daniel Eitan Gal Guy Ido Itai Nadav Noam Omer Ori Ron Tal Yonatan Yuval',
  'Adi Hila Inbar Liat Lior Maya Michal Moran Noa Noga Ronit Shani Shira Tamar Yael Yarden',
);
const _eastAfrican = _Names(
  'Mwangi Otieno Kamau Ochieng Wanjiru Kiprop Njoroge Mutua Okello Mugisha Byaruhanga Mushi Mwakyusa Banda Phiri Tembo Habimana Uwimana Nkurunziza Juma',
  'Baraka Brian Collins Daudi Dennis Emmanuel Hassan Innocent James Joseph Juma Kelvin Musa Patrick Paul Peter Rashidi Samuel Simon Victor',
  'Achieng Agnes Akinyi Amina Asha Beatrice Brenda Esther Faith Grace Joyce Mary Mercy Neema Nyambura Rehema Ruth Sarah Wanjiku Zawadi',
);
const _hornAfrican = _Names(
  'Tesfaye Bekele Haile Tadesse Girma Abebe Mengistu Kebede Gebre Alemu Warsame Abdi Hassan Farah Osman Deng Garang Lual Ahmed Idris',
  'Abdi Abel Biniam Dawit Elias Ermias Filmon Henok Ismail Khalid Mahad Mohamed Robel Samuel Yared Yonas Yusuf Zerihun',
  'Abeba Almaz Amina Ayan Bethlehem Fowzia Hana Helen Hodan Liya Mahlet Meron Rahel Sagal Sara Selam Tigist Yodit',
);
const _southAfrican = _Names(
  'Dlamini Nkosi Ndlovu Khumalo Mokoena Sithole Mahlangu Molefe Zulu Naidoo Botha van_Wyk Moyo Ncube Sibanda Chikwanha Motswana Nujoma Mabuza Tau',
  'Andile Bongani Farai Kabelo Lwazi Mandla Musa Sibusiso Sipho Tatenda Tendai Thabo Themba Tshepo Tumelo Vusi Blessing Kagiso',
  'Ayanda Chipo Kagiso Lerato Lindiwe Naledi Nomsa Nompumelelo Palesa Refilwe Rudo Tariro Thandi Thandeka Tsitsi Zanele Zodwa Busisiwe',
);
const _ghanaian = _Names(
  'Mensah Owusu Boateng Asante Osei Agyeman Appiah Amoah Antwi Ofori Addo Quaye Johnson Kamara Sesay Conteh Koroma Cole Jallow Ceesay',
  'Abdul Alhaji Daniel Ebrima Emmanuel Ernest Francis Ibrahim Isaac Kofi Kojo Kwabena Kwaku Kwame Lamin Nana Samuel Yaw',
  'Abena Adwoa Afia Akosua Akua Ama Araba Efua Esi Fatmata Gifty Isatou Mariama Priscilla Mabinty Naana Yaa Comfort',
);
const _malagasy = _Names(
  'Rakoto Rabe Randria Rasoa Ravelo Rajaona Andria Razafy Ramaroson Rasolofo Ratsimba Rabary Rakotobe Randrianasolo Razanaka Ravalison',
  'Andry Faniry Hery Mamy Naina Solofo Tahina Tiana Toky Zo Fidy Lova Mihaja Ny_Aina Rivo',
  'Fara Haja Hanitra Lalao Mialy Noro Onja Sahondra Voahangy Vola Aina Bakoly Fanja Lanto Miora',
);
const _lusoAfrican = _Names(
  'Silva Santos Fernandes Neto Domingos Manuel Cardoso Tavares Monteiro Gomes Semedo Andrade Mucavele Sitoe Lopes Pereira',
  'Adilson Carlos Dário Edson Gilberto Hélder Ivandro João Jorge Mário Nelson Nuno Osvaldo Paulo Pedro Yuri',
  'Ana Carla Celeste Cátia Edna Elisa Isabel Júlia Leila Lurdes Maria Marisa Neusa Rosa Telma Yolanda',
);
const _pacific = _Names(
  'Tuilagi Faleolo Leota Tupou Vea Fifita Waqa Ratu Naivalu Vakatawa Teriipaia Kaltack Kalo Wale Toroa Tekena',
  'Alani Apisai Epeli Ioane Isikeli Joeli Kavika Manu Mosese Semi Sione Tane Tavita Tevita Tomasi Viliame',
  'Ana Alisi Ema Hina Lani Leilani Litia Lupe Mele Moana Sala Salote Seini Sina Tiare Vaiana',
);

/// The names of the countries without players of their own in the ranking.
final _kindred = {
  for (final MapEntry(:key, :value) in const {
    'TH': _thaiNames,
    'KH LA': _khmerLao,
    'MM': _burmese,
    'PH TL GU PW': _filipino,
    'BN': _malay,
    'KP': _korean,
    'MN KZ KG UZ TM TJ': _steppe,
    'BD PK AF MV': _desi,
    'NP BT': _nepali,
    'LK': _lankan,
    'BH IQ JO KW LB OM PS QA SA SY AE YE EG LY SD': _gulf,
    'DZ MA TN MR': _maghrebi,
    'IR': _persian,
    'TR': _turkish,
    'AZ AM GE': _caucasian,
    'GR CY': _greek,
    'AL XK': _albanian,
    'SE': _swedish,
    'NO': _norwegian,
    'IS': _icelandic,
    'FO GL': _danish,
    'FI': _finnish,
    'EE LV LT': _baltic,
    'DE AT CH LI LU': _german,
    'NL BE SR AW': _dutch,
    'PL': _polish,
    'CZ SK': _czech,
    'HU': _hungarian,
    'RU UA BY': _russian,
    'RS HR BA ME MK SI BG': _balkan,
    'RO MD': _romanian,
    'IT SM MT': _italian,
    'ES AD GI AR UY BO CL CO CR CU DO EC SV GT HN MX NI PA PY PE PR VE GQ':
        _spanish,
    'PT': _brazilian,
    'MC': _french,
    'IL': _hebrew,
    'IE BS BB BZ DM GD GY JM LC TT MU': _british,
    'HT RE SC': _caribbean,
    'KE UG TZ RW BI MW ZM KM': _eastAfrican,
    'ET ER SO DJ SS': _hornAfrican,
    'ZA ZW BW NA LS SZ': _southAfrican,
    'GH GM LR SL': _ghanaian,
    'BJ BF CM CF TD CG CD CI GA GN ML NE SN TG': _frenchAfrican,
    'AO CV GW MZ ST': _lusoAfrican,
    'MG': _malagasy,
    'FJ WS TO TV KI MH FM NR NC PF CK SB VU PG': _pacific,
  }.entries)
    for (final code in key.split(' ')) code: value,
};

/// Players everyone knows, by family and first name in any order, and
/// families that belong to one of them alone.
const _real = [
  'nguyen tien minh', 'nguyen thuy linh', 'le duc phat', 'nguyen hai dang', //
  'vu thi trang', 'lin dan', 'chen long', 'chen jin', 'shi yuqi', //
  'li shifeng', 'lu guangzu', 'chen yufei', 'he bingjiao', 'wang zhiyi', //
  'han yue', 'li xuerui', 'wang yihan', 'wang shixian', 'xie xingfang', //
  'zhang ning', 'an seyoung', 'ahn seyoung', 'son wanho', 'lee hyunil', //
  'sung jihyun', 'heo kwanghee', 'jeon hyeokjin', 'sim yujin', //
  'kim gaeun', 'lee chong wei', 'lee zii jia', 'goh jin wei', //
  'ng tze yong', 'lee yew sin', 'akane yamaguchi', 'nozomi okuhara', //
  'kento momota', 'kenta nishimoto', 'kodai naraoka', 'sayaka takahashi', //
  'aya ohori', 'koki watanabe', 'natsuki nidaira', 'taufik hidayat', //
  'jonatan christie', 'anthony ginting', 'chico wardoyo', 'lakshya sen', //
  'saina nehwal', 'srikanth kidambi', 'viktor axelsen', 'anders antonsen', //
  'rasmus gemke', 'peter gade', 'jan jorgensen', 'mia blichfeldt', //
  'line kjaersfeldt', 'line christophersen', 'hans vittinghus', //
  'alex lanier', 'christo popov', 'toma popov', 'brice leverdez', //
  'qi xuefei', 'ygor coelho', 'juliana vieira', 'chen tianchen', //
];

const _plain = {
  'àáâãäåạảấầẩẫậắằẳẵặăāæ': 'a', 'èéêëẹẻẽếềểễệ': 'e', 'ìíîïịỉĩ': 'i', //
  'òóôõöøọỏốồổỗộớờởỡợơ': 'o', 'ùúûüụủũứừửữựư': 'u', 'ỳýỵỷỹÿ': 'y', //
  'đ': 'd', 'ç': 'c', 'ñ': 'n',
};

/// [name] in plain small letters, its words in alphabetical order.
String _key(String name) {
  var plain = name.toLowerCase();
  for (final MapEntry(:key, :value) in _plain.entries) {
    plain = plain.replaceAll(RegExp('[$key]'), value);
  }
  return (plain.split(' ')..sort()).join(' ');
}

final _taken = {for (final name in _real) _key(name)};

_Names _namesOf(String nation, Kin kin) =>
    _kindred[nation] ?? _byKin(nation, kin);

_Names _byKin(String nation, Kin kin) => switch (kin) {
  Kin.viet => _viet,
  Kin.chinese =>
    nation == 'CN'
        ? _chinese
        : nation == 'ID'
        ? _indonesian
        : _chineseAbroad,
  Kin.korean => _korean,
  Kin.japanese => nation == 'BR' ? _japaneseBrazilian : _japanese,
  Kin.malay => nation == 'MY' ? _malay : _indonesian,
  Kin.thai => _malay,
  Kin.indian => _indian,
  Kin.nordic => _danish,
  Kin.british => _british,
  Kin.french => nation == 'BR' ? _brazilian : _french,
  Kin.latin => _brazilian,
  Kin.arab => _arab,
  Kin.african => nation == 'FR' ? _frenchAfrican : _nigerian,
  Kin.caribbean => nation == 'BR' ? _brazilian : _caribbean,
  _ => _viet,
};

/// The longest name there is room for everywhere it is shown.
const longestName = 20;

/// Makes up an athlete for each of [nations], no two of them with the same
/// name and hardly any with the same first name or the same face. None has a
/// name of those [besides] them.
List<Athlete> drawLineup(
  Random dice,
  List<String> nations, {
  required bool woman,
  Iterable<String> besides = const [],
}) {
  final used = {for (final name in besides) _key(name)},
      words = <String, int>{};
  final faces = <(int, int, int, int), int>{};
  return [
    for (final nation in nations)
      () {
        late Look look;
        late Kin kin;
        for (int again = 0; again < 6; again++) {
          (kin, look) = Look.born(dice, nation, woman: woman);
          // Not the same hair on the same face twice.
          if (faces[(look.face, look.hair, look.tone, look.shape)] == null) {
            break;
          }
        }
        faces[(look.face, look.hair, look.tone, look.shape)] = 1;
        final from = _namesOf(nation, kin);
        var name = '';
        for (int again = 0; again < 400; again++) {
          name = from.make(dice, woman: woman);
          if (name.length > longestName) continue;
          final key = _key(name);
          if (_taken.contains(key) || used.contains(key)) continue;
          // The first name is what sets two players apart.
          final own = from.order == _Order.familyFirst
              ? name.split(' ').last
              : name.split(' ').first;
          // A large field from one country has to share some.
          if (again < 300 && (words[own] ?? 0) > again ~/ 60) continue;
          used.add(key);
          words[own] = (words[own] ?? 0) + 1;
          break;
        }
        return (name: name, nation: nation, look: look);
      }(),
  ];
}
