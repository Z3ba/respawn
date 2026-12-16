import '../models/shop_models.dart';

const demoCategories = [
  Category(id: 'keyboards', name: 'Tastature'),
  Category(id: 'mice', name: 'Miševi'),
  Category(id: 'headsets', name: 'Slušalice'),
  Category(id: 'mats', name: 'Podloge'),
];

const demoProducts = [
  Product(
    id: 'nova-tkl',
    categoryId: 'keyboards',
    name: 'Nova TKL',
    brand: 'Nova',
    description:
        'Kompaktna mehanička tastatura koja ostavlja više prostora za miš.',
    priceMinor: 1299000,
    stock: 8,
    imageUrl: 'assets/products/nova-tkl.jpg',
    attributes: {
      'Raspored': 'TKL (87 tastera)',
      'Prekidači': 'Linearni',
      'Povezivanje': 'USB-C',
    },
  ),
  Product(
    id: 'orbit-104',
    categoryId: 'keyboards',
    name: 'Orbit 104',
    brand: 'Orbit',
    description:
        'Mehanička tastatura punog formata sa izdvojenim numeričkim delom.',
    priceMinor: 1599000,
    stock: 3,
    imageUrl: 'assets/products/orbit-104.jpg',
    attributes: {
      'Raspored': '104 tastera',
      'Prekidači': 'Taktilni',
      'Povezivanje': 'USB-C',
    },
  ),
  Product(
    id: 'pulse-x1',
    categoryId: 'mice',
    name: 'Pulse X1',
    brand: 'Pulse',
    description: 'Lagan bežični miš sa preciznim senzorom i dva bočna tastera.',
    priceMinor: 749000,
    stock: 12,
    imageUrl: 'assets/products/pulse-x1.jpg',
    attributes: {
      'Masa': '62 g',
      'Senzor': '26.000 DPI',
      'Povezivanje': '2,4 GHz / USB-C',
    },
  ),
  Product(
    id: 'drift-air',
    categoryId: 'mice',
    name: 'Drift Air',
    brand: 'Drift',
    description:
        'Simetričan bežični miš namenjen brzom pomeranju uz mali otpor.',
    priceMinor: 999000,
    stock: 5,
    imageUrl: 'assets/products/drift-air.jpg',
    attributes: {
      'Masa': '55 g',
      'Senzor': '30.000 DPI',
      'Povezivanje': '2,4 GHz / USB-C',
    },
  ),
  Product(
    id: 'echo-pro',
    categoryId: 'headsets',
    name: 'Echo Pro',
    brand: 'Echo',
    description:
        'Zatvorene slušalice sa odvojivim mikrofonom za razgovor u igri.',
    priceMinor: 1099000,
    stock: 6,
    imageUrl: 'assets/products/echo-pro.jpg',
    attributes: {
      'Drajveri': '50 mm',
      'Mikrofon': 'Odvojiv',
      'Povezivanje': '3,5 mm',
    },
  ),
  Product(
    id: 'echo-frost',
    categoryId: 'headsets',
    name: 'Echo Frost',
    brand: 'Echo',
    description:
        'Bežične slušalice sa mekanim jastučićima i podesivim mikrofonom.',
    priceMinor: 1399000,
    stock: 0,
    imageUrl: 'assets/products/echo-frost.jpg',
    attributes: {
      'Drajveri': '40 mm',
      'Baterija': 'Do 32 h',
      'Povezivanje': '2,4 GHz / Bluetooth',
    },
  ),
  Product(
    id: 'glide-m',
    categoryId: 'mats',
    name: 'Glide M',
    brand: 'Glide',
    description: 'Tekstilna podloga sa gumenom bazom i prošivenim ivicama.',
    priceMinor: 249000,
    stock: 16,
    imageUrl: 'assets/products/glide-m.jpg',
    attributes: {
      'Dimenzije': '360 × 300 mm',
      'Površina': 'Tekstil',
      'Debljina': '3 mm',
    },
  ),
  Product(
    id: 'grid-xl',
    categoryId: 'mats',
    name: 'Grid XL',
    brand: 'Glide',
    description:
        'Široka podloga za tastaturu i miš sa diskretnom geometrijskom šarom.',
    priceMinor: 399000,
    stock: 9,
    imageUrl: 'assets/products/grid-xl.jpg',
    attributes: {
      'Dimenzije': '900 × 400 mm',
      'Površina': 'Tekstil',
      'Debljina': '4 mm',
    },
  ),
];

const demoBuyerCode = 'kupac';
const demoAdminCode = 'admin';
const demoBuyer = AppUser(
  id: 'demo-buyer',
  displayName: 'Kupac',
  email: 'kupac@example.test',
);
const demoAdmin = AppUser(
  id: 'demo-admin',
  displayName: 'Administrator',
  email: 'admin@example.test',
  role: UserRole.admin,
);

const sampleDelivery = DeliveryAddress(
  fullName: 'Marko Petrović',
  phone: '+381 60 000 0000',
  street: 'Probna ulica 12',
  city: 'Novi Sad',
  postalCode: '21000',
);
