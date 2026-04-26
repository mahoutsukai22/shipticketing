import { useEffect, useState } from 'react';
import { supabase, ShipCategory } from '../lib/supabase';
import {
  Search,
  Plus,
  Pencil,
  Trash2,
  X,
  Tag,
  Ship,
  Layers,
  RefreshCw,
  ShieldCheck,
  Activity,
  PlusCircle,
  XCircle,
  Hash,
  Info,
  ChevronRight
} from 'lucide-react';

interface CategoryWithStats extends ShipCategory {
  _count?: {
    vessels: number;
  };
}

export default function Categories() {
  const [categories, setCategories] = useState<CategoryWithStats[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  // Modals state
  const [showModal, setShowModal] = useState(false);
  const [editingCategory, setEditingCategory] = useState<ShipCategory | null>(null);

  // Form state
  const [formData, setFormData] = useState({
    name: '',
    icon_name: 'Ship',
  });

  const fetchData = async () => {
    setLoading(true);
    try {
      const [categoriesRes, shipsRes] = await Promise.all([
        supabase.from('categories').select('*').order('name'),
        supabase.from('vessels').select('category_id'),
      ]);

      if (categoriesRes.error) throw categoriesRes.error;

      const shipCounts = (shipsRes.data || []).reduce((acc: any, curr: any) => {
        if (curr.category_id) {
          acc[curr.category_id] = (acc[curr.category_id] || 0) + 1;
        }
        return acc;
      }, {});

      const categoriesWithStats = (categoriesRes.data || []).map((cat: any) => ({
        ...cat,
        _count: {
          vessels: shipCounts[cat.id] || 0
        }
      }));

      setCategories(categoriesWithStats as CategoryWithStats[]);
    } catch (error) {
      console.error('Error fetching classification data:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const filteredCategories = categories.filter((cat) =>
    cat.name.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    const categoryData = {
      name: formData.name,
      icon_name: formData.icon_name,
    };

    try {
      if (editingCategory) {
        const { error } = await supabase.from('categories').update(categoryData).eq('id', editingCategory.id);
        if (error) throw error;
      } else {
        const { error } = await supabase.from('categories').insert(categoryData);
        if (error) throw error;
      }

      setShowModal(false);
      setEditingCategory(null);
      setFormData({ name: '', icon_name: 'Ship' });
      fetchData();
    } catch (error: any) {
      alert(`Classification error: ${error.message}`);
    }
  };

  const handleEdit = (category: ShipCategory) => {
    setEditingCategory(category);
    setFormData({
      name: category.name,
      icon_name: category.icon_name || 'Ship',
    });
    setShowModal(true);
  };

  const handleDelete = async (id: string) => {
    const category = categories.find(c => c.id === id);
    if (category?._count?.vessels && category._count.vessels > 0) {
      alert(`Deletion Blocked: ${category._count.vessels} vessels are currently registered under this class. Reassign them before removal.`);
      return;
    }

    if (!confirm('Governance Warning: Permanent removal of this vessel classification. Proceed?')) return;

    try {
      const { error } = await supabase.from('categories').delete().eq('id', id);
      if (error) throw error;
      fetchData();
    } catch (error: any) {
      alert(`Deletion failed: ${error.message}`);
    }
  };

  if (loading && categories.length === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <Layers className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-black tracking-widest uppercase text-xs">Syncing Classifications...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen">
      {/* Header Section */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Vessel Classes</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-emerald-500" />
            Define and manage fleet categories and service levels
          </p>
        </div>
        <div className="flex gap-4">
          <button
            onClick={fetchData}
            className="group p-4 bg-white border-2 border-gray-100 rounded-3xl hover:border-blue-500 hover:shadow-xl transition-all active:scale-95"
          >
             <RefreshCw className={`w-6 h-6 text-gray-600 group-hover:text-blue-600 ${loading ? 'animate-spin' : ''}`} />
          </button>
          <button
            onClick={() => { setEditingCategory(null); setFormData({ name: '', icon_name: 'Ship' }); setShowModal(true); }}
            className="flex items-center gap-3 bg-blue-600 text-white px-8 py-4 rounded-[28px] hover:bg-blue-700 shadow-xl shadow-blue-200 transition-all active:scale-95 font-black uppercase text-xs tracking-widest"
          >
            <PlusCircle className="w-5 h-5" />
            New Classification
          </button>
        </div>
      </div>

      {/* Stats Summary */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-indigo-50 flex items-center justify-center text-indigo-600">
            <Layers size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Defined Classes</p>
            <p className="text-3xl font-black text-gray-900">{categories.length}</p>
          </div>
        </div>
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-emerald-50 flex items-center justify-center text-emerald-600">
            <Ship size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Categorized Vessels</p>
            <p className="text-3xl font-black text-gray-900">
              {categories.reduce((sum, cat) => sum + (cat._count?.vessels || 0), 0)}
            </p>
          </div>
        </div>
      </div>

      {/* Search Bar */}
      <div className="relative group max-w-2xl">
        <Search className="absolute left-5 top-1/2 -translate-y-1/2 w-6 h-6 text-gray-400 group-focus-within:text-blue-500 transition-colors" />
        <input
          type="text"
          placeholder="Filter by class name..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          className="w-full pl-14 pr-6 py-5 rounded-[28px] bg-white border-2 border-transparent focus:border-blue-500 focus:ring-0 outline-none transition-all shadow-xl shadow-gray-200/50 text-gray-700 font-medium placeholder:text-gray-300"
        />
      </div>

      {/* Categories Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        {filteredCategories.length === 0 ? (
          <div className="col-span-full py-32 text-center bg-white rounded-[48px] border-2 border-dashed border-gray-100">
            <div className="flex flex-col items-center gap-4 opacity-20">
              <Tag size={64} />
              <span className="text-lg font-black uppercase tracking-widest">No classifications found</span>
            </div>
          </div>
        ) : (
          filteredCategories.map((category) => (
            <div key={category.id} className="bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 p-10 hover:scale-[1.02] transition-all group flex flex-col">
              <div className="flex justify-between items-start mb-8">
                <div className="w-20 h-20 rounded-3xl bg-gradient-to-br from-blue-50 to-indigo-50 flex items-center justify-center text-blue-600 border border-blue-100 group-hover:scale-110 transition-transform">
                  <Tag size={32} />
                </div>
                <div className="text-right">
                  <span className="px-4 py-2 bg-gray-50 text-gray-400 text-[10px] font-black rounded-xl uppercase tracking-widest border border-gray-100 group-hover:border-blue-200 group-hover:text-blue-500 transition-all">
                    ID: {category.id.substring(0, 4)}
                  </span>
                </div>
              </div>

              <div>
                <h3 className="text-3xl font-black text-gray-900 group-hover:text-blue-600 transition-colors">{category.name}</h3>
                <div className="flex items-center gap-3 mt-3">
                  <div className="flex -space-x-2">
                    {[...Array(Math.min(category._count?.vessels || 0, 3))].map((_, i) => (
                      <div key={i} className="w-8 h-8 rounded-full bg-white border-2 border-blue-100 flex items-center justify-center shadow-sm">
                        <Ship size={12} className="text-blue-500" />
                      </div>
                    ))}
                    {(category._count?.vessels || 0) > 3 && (
                      <div className="w-8 h-8 rounded-full bg-gray-900 border-2 border-white flex items-center justify-center text-[10px] font-black text-white">
                        +{(category._count?.vessels || 0) - 3}
                      </div>
                    )}
                  </div>
                  <span className="text-xs font-bold text-gray-400 uppercase tracking-widest">
                    {(category._count?.vessels || 0)} Operational Vessels
                  </span>
                </div>
              </div>

              <div className="mt-12 flex gap-4">
                <button
                  onClick={() => handleEdit(category)}
                  className="flex-1 flex items-center justify-center gap-2 py-4 bg-gray-50 text-gray-900 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-gray-900 hover:text-white transition-all shadow-sm"
                >
                  <Pencil className="w-4 h-4" /> Edit
                </button>
                <button
                  onClick={() => handleDelete(category.id)}
                  className="flex-1 flex items-center justify-center gap-2 py-4 bg-red-50 text-red-600 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-red-600 hover:text-white transition-all shadow-sm"
                >
                  <Trash2 className="w-4 h-4" /> Remove
                </button>
              </div>
            </div>
          ))
        )}
      </div>

      {/* Registry Modal */}
      {showModal && (
        <div className="fixed inset-0 bg-gray-900/80 backdrop-blur-xl flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-[56px] w-full max-w-xl shadow-3xl overflow-hidden animate-in fade-in slide-in-from-bottom-8 duration-300">
            <div className="flex items-center justify-between p-10 border-b border-gray-50 bg-gray-50/50">
              <div className="flex items-center gap-5">
                <div className={`p-4 rounded-[24px] shadow-lg ${editingCategory ? 'bg-gradient-to-br from-amber-400 to-orange-500 text-white' : 'bg-gradient-to-br from-blue-500 to-indigo-600 text-white'}`}>
                  <Tag className="w-6 h-6" />
                </div>
                <h3 className="text-3xl font-black text-gray-900 tracking-tight">{editingCategory ? 'Update Class' : 'New Class'}</h3>
              </div>
              <button onClick={() => setShowModal(false)} className="text-gray-300 hover:text-gray-600 transition-colors">
                <XCircle className="w-10 h-10" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="p-12 space-y-8">
              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Classification Name</label>
                <input
                  type="text"
                  value={formData.name}
                  onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                  className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                  placeholder="e.g., Luxury Express, Fast Craft"
                  required
                />
              </div>

              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Visual Identifier (Icon)</label>
                <div className="relative">
                  <Hash className="absolute left-6 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-300" />
                  <input
                    type="text"
                    value={formData.icon_name}
                    onChange={(e) => setFormData({ ...formData, icon_name: e.target.value })}
                    className="w-full pl-14 pr-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="Reference name (e.g. Anchor, Star)"
                  />
                </div>
                <div className="flex items-center gap-2 mt-2 px-1 text-[10px] text-gray-400 font-bold uppercase tracking-tighter">
                  <Info className="w-3 h-3" />
                  Determines the iconography used across passenger apps
                </div>
              </div>

              <div className="flex gap-6 pt-6">
                <button
                  type="button"
                  onClick={() => setShowModal(false)}
                  className="flex-1 px-4 py-6 border-2 border-gray-100 text-gray-400 font-black rounded-3xl hover:bg-gray-50 transition-all uppercase text-[10px] tracking-widest"
                >
                  Discard
                </button>
                <button
                  type="submit"
                  className="flex-1 px-4 py-6 bg-gray-900 text-white font-black rounded-3xl hover:bg-black shadow-2xl shadow-gray-200 transition-all active:scale-95 uppercase text-[10px] tracking-widest"
                >
                  {editingCategory ? 'Apply Changes' : 'Confirm Class'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
