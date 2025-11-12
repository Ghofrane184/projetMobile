import '../models/outfit.dart';

final List<Outfit> dummyOutfits = [
  Outfit(
    id: '1',
    name: 'Casual Skirt',
    imagePath:
    'lib/assets/outfits/skirt.jpg',
    price: 29.99,
    gender: 'Female',
    morphologies: ['Triangle', 'Rectangle'],
    seasons: ['Summer'],
    matchScore: 92,
  ),
  Outfit(
    id: '2',
    name: 'Denim Jeans',
    imagePath: 'lib/assets/outfits/jean.jpg' ,   price: 49.99,
    gender: 'Female',
    morphologies: ['Triangle', 'Rectangle'],
    seasons: ['Summer'],
    matchScore: 85,
  ),
  Outfit(
    id: '3',
    name: 'Floral Skirt',
    imagePath:
    'lib/assets/outfits/floratskirt.jpg',    price: 35.99,

    gender: 'Female',
    morphologies: ['Hourglass', 'Pear'],
    seasons: ['Summer', 'Spring'],
    matchScore: 90,
  ),
  Outfit(
    id: '4',
    name: 'Elegant Blazer',
    imagePath:
    'lib/assets/outfits/blazer.jpg' ,   price: 79.99,
    gender: 'Unisex',
    morphologies: ['Triangle', 'Rectangle'],
    seasons: ['Autumn', 'Winter'],
    matchScore: 88,
  ),
  Outfit(
    id: '5',
    name: 'Cozy Sweater',
    imagePath:
    'lib/assets/outfits/sweater.jpg' ,   price: 39.99,
    gender: 'Male',
    morphologies: ['Oval', 'Rectangle'],
    seasons: ['Winter'],
    matchScore: 93,
  ),
  Outfit(
    id: '6',
    name: 'Sporty Hoodie',
    imagePath:
    'lib/assets/outfits/hoodie.jpg' ,   price: 45.99,
    gender: 'Unisex',
    morphologies: ['All'],
    seasons: ['All'],
    matchScore: 89,
  ),
];
