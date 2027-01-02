export const DEFAULT_CATEGORIES = [
  { name: 'Food & Dining', icon: 'utensils', color: '#FF6B6B', type: 'expense' },
  { name: 'Groceries', icon: 'shopping-basket', color: '#FFA500', type: 'expense' },
  { name: 'Transport', icon: 'car', color: '#4A90E2', type: 'expense' },
  { name: 'Bills & Utilities', icon: 'receipt', color: '#7B68EE', type: 'expense' },
  { name: 'Health', icon: 'heart-pulse', color: '#50C878', type: 'expense' },
  { name: 'Others', icon: 'circle-help', color: '#64748B', type: 'expense' },
  { name: 'Salary', icon: 'wallet', color: '#50C878', type: 'income' },
  { name: 'Business', icon: 'briefcase-business', color: '#4A90E2', type: 'income' },
  { name: 'Freelance', icon: 'laptop', color: '#7B68EE', type: 'income' },
  { name: 'Interest', icon: 'chart-line', color: '#FFA500', type: 'income' },
  { name: 'Gifts', icon: 'gift', color: '#FF69B4', type: 'income' },
  { name: 'Others', icon: 'circle-help', color: '#10B981', type: 'income' },
];

export const DEFAULT_SUBCATEGORIES = {
  'Food & Dining': ['Restaurants', 'Takeout'],
  Groceries: [ 'Dairy', 'Household'],
  Transport: ['Fuel', 'Public Transit' ],
  'Bills & Utilities': ['Electricity', 'Internet'],
  Health: ['Pharmacy',  'Hospital'],
  Salary: ['Base Salary', 'Bonus' ],
  Business: ['Revenue', 'Client Payment' ],
  Freelance: ['Client Payment', 'Projects' ],
  Interest: ['Bank Interest', 'Investment Interest'],
  Gifts: ['Received', 'Family'],
};

export const DEFAULT_NONE_SUBCATEGORY = {
  name: 'None',
  icon: 'circle-help',
  color: '#808080',
};

// Stable Lucide identifiers for seeded subcategories. These are stored in MongoDB.
export const DEFAULT_SUBCATEGORY_ICONS = {
  None: { icon: 'circle-help', color: '#808080' },
  Restaurants: { icon: 'utensils', color: '#FF6B6B' },
  Takeout: { icon: 'shopping-bag', color: '#F97316' },
  Dairy: { icon: 'shopping-basket', color: '#F59E0B' },
  Household: { icon: 'house', color: '#8B5CF6' },
  Fuel: { icon: 'car', color: '#4A90E2' },
  'Public Transit': { icon: 'train', color: '#2563EB' },
  Electricity: { icon: 'lightbulb', color: '#EAB308' },
  Internet: { icon: 'wifi', color: '#0EA5E9' },
  Pharmacy: { icon: 'heart-pulse', color: '#10B981' },
  Hospital: { icon: 'heart-pulse', color: '#EF4444' },
  'Base Salary': { icon: 'wallet', color: '#16A34A' },
  Bonus: { icon: 'badge-percent', color: '#22C55E' },
  Revenue: { icon: 'briefcase-business', color: '#2563EB' },
  'Client Payment': { icon: 'banknote', color: '#16A34A' },
  Projects: { icon: 'wrench', color: '#7C3AED' },
  'Bank Interest': { icon: 'chart-line', color: '#0F766E' },
  'Investment Interest': { icon: 'coins', color: '#CA8A04' },
  Received: { icon: 'gift', color: '#DB2777' },
  Family: { icon: 'house', color: '#EC4899' },
};

export const DEFAULT_PAYMENT_TYPES = [
  { name: 'UPI', type: 'expense', icon: 'smartphone', color: '#00C99A' },
  { name: 'Credit Card', type: 'expense', icon: 'credit-card', color: '#8B5CF6' },
  { name: 'Bank Transfer', type: 'expense', icon: 'landmark', color: '#3B82F6' },
  { name: 'Cash', type: 'expense', icon: 'banknote', color: '#F59E0B' },
  { name: 'Debit Card', type: 'expense', icon: 'credit-card', color: '#8B5CF6' },
  { name: 'Bank Transfer', type: 'income', icon: 'landmark', color: '#3B82F6' },
  { name: 'Cash', type: 'income', icon: 'banknote', color: '#F59E0B' },
  { name: 'UPI', type: 'income', icon: 'smartphone', color: '#00C99A' }
];

export function getDefaultSubcategoryNames(categoryName = '') {
  return [DEFAULT_NONE_SUBCATEGORY.name, ...(DEFAULT_SUBCATEGORIES[categoryName] || [])];
}

export function getDefaultSubcategoryData(name) {
  return {
    name,
    ...(DEFAULT_SUBCATEGORY_ICONS[name] || {
      icon: 'circle-help',
      color: '#64748B',
    }),
  };
}
