import { useEffect, useState } from 'react';
import { supabase, Ship, ShipCategory } from '../lib/supabase';
import {
  Search,
  Plus,
  Pencil,
  Trash2,
  X,
  Ship as ShipIcon,
  ImageIcon,
  Anchor,
  Activity,
  RefreshCw,
  ShieldCheck,
  Info,
  Navigation,
  Layers,
  XCircle,
  PlusCircle,
  Camera
} from 'lucide-react';

interface ShipWithStats extends Ship {
  _count?: {
    trip_schedules: number;
  };
}

export default function Ships() {
  const [ships, setShips] = useState<ShipWithStats[]>([]);
  const [categories, setCategories] = useState<ShipCategory[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  // Modals state
  const [showModal, setShowModal] = useState(false);
  const [editingShip, setEditingShip] = useState<Ship | null>(null);

  // Form state
  const [formData, setFormData] = useState({
    name: '',
    code: '',
    description: '',
    category_id: '',
    image_url: '',
  });

  const fetchData = async () => {
    setLoading(true);
    try {
      const [shipsRes, categoriesRes, schedulesRes] = await Promise.all([
        supabase.from('vessels').select('*, categories(*)').order('name'),
        supabase.from('categories').select('*').order('name'),
        supabase.from('trip_schedules').select('vessel_id'),
      ]);

      if (shipsRes.error) throw shipsRes.error;
      if (categoriesRes.error) throw categoriesRes.error;

      const scheduleCounts = (schedulesRes.data || []).reduce((acc: any, curr: any) => {
        acc[curr.vessel_id] = (acc[curr.vessel_id] || 0) + 1;
        return acc;
      }, {});

      const shipsWithStats = (shipsRes.data || []).map((ship: any) => ({
        ...ship,
        _count: {
          trip_schedules: scheduleCounts[ship.id] || 0
        }
      }));

      setShips(shipsWithStats as ShipWithStats[]);
      setCategories((categoriesRes.data || []) as ShipCategory[]);
    } catch (error) {
      console.error('Error fetching fleet data:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const filteredShips = ships.filter((ship) =>
    ship.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    ship.code.toLowerCase().includes(searchQuery.toLowerCase()) ||
    ship.categories?.name.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    const shipData = {
      name: formData.name,
      code: formData.code,
      description: formData.description,
      category_id: formData.category_id || null,
      image_url: formData.image_url || null,
    };

    try {
      if (editingShip) {
        const { error } = await supabase.from('vessels').update(shipData).eq('id', editingShip.id);
        if (error) throw error;
      } else {
        const { error } = await supabase.from('vessels').insert(shipData);
        if (error) throw error;
      }

      setShowModal(false);
      setEditingShip(null);
      resetForm();
      fetchData();
    } catch (error: any) {
      alert(`Fleet registry error: ${error.message}`);
    }
  };

  const resetForm = () => {
    setFormData({
      name: '',
      code: '',
      description: '',
      category_id: '',
      image_url: ''
    });
  };

  const handleEdit = (ship: Ship) => {
    setEditingShip(ship);
    setFormData({
      name: ship.name,
      code: ship.code,
      description: ship.description || '',
      category_id: ship.category_id || '',
      image_url: ship.image_url || '',
    });
    setShowModal(true);
  };

  const handleDelete = async (id: string) => {
    const ship = ships.find(s => s.id === id);
    if (ship?._count?.trip_schedules && ship._count.trip_schedules > 0) {
      alert(`Decommission Blocked: This vessel has ${ship._count.trip_schedules} active schedules. Reassign schedules before deletion.`);
      return;
    }

    if (!confirm('Registry Warning: Permanent removal of this vessel from the fleet. Proceed?')) return;

    try {
      const { error } = await supabase.from('vessels').delete().eq('id', id);
      if (error) throw error;
      fetchData();
    } catch (error: any) {
      alert(`Deletion failed: ${error.message}`);
    }
  };

  if (loading && ships.length === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <Anchor className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-black tracking-widest uppercase text-xs">Accessing Fleet Records...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen">
      {/* Header Section */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Fleet Command</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-emerald-500" />
            Registry and management of all active vessels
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
            onClick={() => { setEditingShip(null); resetForm(); setShowModal(true); }}
            className="flex items-center gap-3 bg-blue-600 text-white px-8 py-4 rounded-[28px] hover:bg-blue-700 shadow-xl shadow-blue-200 transition-all active:scale-95 font-black uppercase text-xs tracking-widest"
          >
            <PlusCircle className="w-5 h-5" />
            Registry New Vessel
          </button>
        </div>
      </div>

      {/* Fleet Stats Overview */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-blue-50 flex items-center justify-center text-blue-600">
            <ShipIcon size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Total Fleet</p>
            <p className="text-3xl font-black text-gray-900">{ships.length}</p>
          </div>
        </div>
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-emerald-50 flex items-center justify-center text-emerald-600">
            <Navigation size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">In Operation</p>
            <p className="text-3xl font-black text-gray-900">{ships.filter(s => (s._count?.trip_schedules || 0) > 0).length}</p>
          </div>
        </div>
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-purple-50 flex items-center justify-center text-purple-600">
            <Layers size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Vessel Classes</p>
            <p className="text-3xl font-black text-gray-900">{categories.length}</p>
          </div>
        </div>
      </div>

      {/* Search Bar */}
      <div className="relative group max-w-2xl">
        <Search className="absolute left-5 top-1/2 -translate-y-1/2 w-6 h-6 text-gray-400 group-focus-within:text-blue-500 transition-colors" />
        <input
          type="text"
          placeholder="Search by vessel name, code, or class type..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          className="w-full pl-14 pr-6 py-5 rounded-[28px] bg-white border-2 border-transparent focus:border-blue-500 focus:ring-0 outline-none transition-all shadow-xl shadow-gray-200/50 text-gray-700 font-medium placeholder:text-gray-300"
        />
      </div>

      {/* Vessels Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        {filteredShips.length === 0 ? (
          <div className="col-span-full py-32 text-center bg-white rounded-[48px] border-2 border-dashed border-gray-100">
            <div className="flex flex-col items-center gap-4 opacity-20">
              <Anchor size={64} />
              <span className="text-lg font-black uppercase tracking-widest">No vessels matching search</span>
            </div>
          </div>
        ) : (
          filteredShips.map((ship) => (
            <div key={ship.id} className="bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 overflow-hidden hover:scale-[1.02] transition-all group flex flex-col">
              <div className="h-56 bg-gradient-to-br from-gray-100 to-gray-200 relative overflow-hidden">
                {ship.image_url ? (
                  <img src={ship.image_url} alt={ship.name} className="w-full h-full object-cover group-hover:scale-110 transition-transform duration-700" />
                ) : (
                  <div className="w-full h-full flex items-center justify-center">
                    <ShipIcon className="w-24 h-24 text-gray-300 group-hover:rotate-12 transition-transform" />
                  </div>
                )}
                <div className="absolute top-6 left-6 flex flex-col gap-2">
                  <span className="px-4 py-2 bg-black/40 backdrop-blur-md text-white text-[10px] font-black rounded-xl uppercase tracking-widest">
                    {ship.code}
                  </span>
                  {ship.categories && (
                    <span className="px-4 py-2 bg-blue-600 text-white text-[10px] font-black rounded-xl uppercase tracking-widest shadow-lg shadow-blue-200">
                      {ship.categories.name}
                    </span>
                  )}
                </div>
              </div>

              <div className="p-10 flex-1 flex flex-col">
                <div className="flex justify-between items-start mb-4">
                  <div>
                    <h3 className="text-2xl font-black text-gray-900 group-hover:text-blue-600 transition-colors">{ship.name}</h3>
                    <div className="flex items-center gap-2 text-xs text-gray-400 font-bold uppercase tracking-tighter mt-1">
                      <Activity className={`w-3 h-3 ${(ship._count?.trip_schedules || 0) > 0 ? 'text-emerald-500' : 'text-gray-300'}`} />
                      {(ship._count?.trip_schedules || 0) > 0 ? `${ship._count?.trip_schedules} Active Voyages` : 'Available for Deployment'}
                    </div>
                  </div>
                </div>

                <p className="text-gray-500 text-sm font-medium line-clamp-3 mb-8 leading-relaxed">
                  {ship.description || 'No operational description provided for this vessel.'}
                </p>

                <div className="mt-auto flex gap-4">
                  <button
                    onClick={() => handleEdit(ship)}
                    className="flex-1 flex items-center justify-center gap-2 py-4 bg-gray-50 text-gray-900 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-gray-900 hover:text-white transition-all"
                  >
                    <Pencil className="w-4 h-4" /> Edit
                  </button>
                  <button
                    onClick={() => handleDelete(ship.id)}
                    className="flex-1 flex items-center justify-center gap-2 py-4 bg-red-50 text-red-600 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-red-600 hover:text-white transition-all"
                  >
                    <Trash2 className="w-4 h-4" /> Decom
                  </button>
                </div>
              </div>
            </div>
          ))
        )}
      </div>

      {/* Registry Modal */}
      {showModal && (
        <div className="fixed inset-0 bg-gray-900/80 backdrop-blur-xl flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-[56px] w-full max-w-2xl shadow-3xl overflow-hidden animate-in fade-in slide-in-from-bottom-8 duration-300">
            <div className="flex items-center justify-between p-10 border-b border-gray-50 bg-gray-50/50">
              <div className="flex items-center gap-5">
                <div className={`p-4 rounded-[24px] shadow-lg ${editingShip ? 'bg-gradient-to-br from-amber-400 to-orange-500 text-white' : 'bg-gradient-to-br from-blue-500 to-indigo-600 text-white'}`}>
                  <ShipIcon className="w-6 h-6" />
                </div>
                <h3 className="text-3xl font-black text-gray-900 tracking-tight">{editingShip ? 'Update Vessel' : 'Register Vessel'}</h3>
              </div>
              <button onClick={() => setShowModal(false)} className="text-gray-300 hover:text-gray-600 transition-colors">
                <XCircle className="w-10 h-10" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="p-12 space-y-8">
              <div className="grid grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Vessel Name</label>
                  <input
                    type="text"
                    value={formData.name}
                    onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="E.g. MV Ocean Breeze"
                    required
                  />
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Registry Code</label>
                  <input
                    type="text"
                    value={formData.code}
                    onChange={(e) => setFormData({ ...formData, code: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="E.g. OB-001"
                    required
                  />
                </div>
              </div>

              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Vessel Class / Category</label>
                <select
                  value={formData.category_id}
                  onChange={(e) => setFormData({ ...formData, category_id: e.target.value })}
                  className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                  required
                >
                  <option value="">Select operational class</option>
                  {categories.map((cat) => (
                    <option key={cat.id} value={cat.id}>{cat.name}</option>
                  ))}
                </select>
              </div>

              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Image Reference URL</label>
                <div className="relative">
                  <Camera className="absolute left-6 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-300" />
                  <input
                    type="url"
                    value={formData.image_url}
                    onChange={(e) => setFormData({ ...formData, image_url: e.target.value })}
                    className="w-full pl-14 pr-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="https://images.unsplash.com/..."
                  />
                </div>
              </div>

              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Operational Description</label>
                <textarea
                  value={formData.description}
                  onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                  className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700 min-h-[120px]"
                  placeholder="Specify vessel capacity, engine specs, or history..."
                />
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
                  {editingShip ? 'Authorize Update' : 'Finalize Registry'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
