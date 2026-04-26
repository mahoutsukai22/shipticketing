import { useEffect, useState } from 'react';
import { supabase, Port } from '../lib/supabase';
import {
  Search,
  Plus,
  Pencil,
  Trash2,
  X,
  MapPin,
  Navigation,
  Anchor,
  RefreshCw,
  ShieldCheck,
  Activity,
  PlusCircle,
  XCircle,
  Globe,
  Info,
  Map as MapIcon
} from 'lucide-react';

interface PortWithStats extends Port {
  _count?: {
    origin_schedules: number;
    destination_schedules: number;
  };
}

export default function Ports() {
  const [ports, setPorts] = useState<PortWithStats[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  // Modals state
  const [showModal, setShowModal] = useState(false);
  const [editingPort, setEditingPort] = useState<Port | null>(null);

  // Form state
  const [formData, setFormData] = useState({
    name: '',
    city: '',
    code: '',
    country: 'Philippines',
  });

  const fetchData = async () => {
    setLoading(true);
    try {
      const [portsRes, schedulesRes] = await Promise.all([
        supabase.from('ports').select('*').order('name'),
        supabase.from('trip_schedules').select('origin_port_id, destination_port_id'),
      ]);

      if (portsRes.error) throw portsRes.error;

      const scheduleData = schedulesRes.data || [];
      const originCounts = scheduleData.reduce((acc: any, curr: any) => {
        acc[curr.origin_port_id] = (acc[curr.origin_port_id] || 0) + 1;
        return acc;
      }, {});

      const destCounts = scheduleData.reduce((acc: any, curr: any) => {
        acc[curr.destination_port_id] = (acc[curr.destination_port_id] || 0) + 1;
        return acc;
      }, {});

      const portsWithStats = (portsRes.data || []).map((port: any) => ({
        ...port,
        _count: {
          origin_schedules: originCounts[port.id] || 0,
          destination_schedules: destCounts[port.id] || 0
        }
      }));

      setPorts(portsWithStats as PortWithStats[]);
    } catch (error) {
      console.error('Error fetching logistical data:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const filteredPorts = ports.filter((port) =>
    port.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
    port.city.toLowerCase().includes(searchQuery.toLowerCase()) ||
    port.code.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    const portData = {
      name: formData.name,
      city: formData.city,
      code: formData.code.toUpperCase(),
      country: formData.country,
    };

    try {
      if (editingPort) {
        const { error } = await supabase.from('ports').update(portData).eq('id', editingPort.id);
        if (error) throw error;
      } else {
        const { error } = await supabase.from('ports').insert(portData);
        if (error) throw error;
      }

      setShowModal(false);
      setEditingPort(null);
      resetForm();
      fetchData();
    } catch (error: any) {
      alert(`Registry Failure: ${error.message}`);
    }
  };

  const resetForm = () => {
    setFormData({ name: '', city: '', code: '', country: 'Philippines' });
  };

  const handleEdit = (port: Port) => {
    setEditingPort(port);
    setFormData({
      name: port.name,
      city: port.city,
      code: port.code,
      country: port.country,
    });
    setShowModal(true);
  };

  const handleDelete = async (id: string) => {
    const port = ports.find(p => p.id === id);
    const totalActivity = (port?._count?.origin_schedules || 0) + (port?._count?.destination_schedules || 0);

    if (totalActivity > 0) {
      alert(`Decommission Blocked: This port is an active node for ${totalActivity} voyages. Reassign voyages before decommissioning this hub.`);
      return;
    }

    if (!confirm('Registry Warning: Permanent removal of this port from the network. Proceed?')) return;

    try {
      const { error } = await supabase.from('ports').delete().eq('id', id);
      if (error) throw error;
      fetchData();
    } catch (error: any) {
      alert(`Deletion failed: ${error.message}`);
    }
  };

  if (loading && ports.length === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <MapPin className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-black tracking-widest uppercase text-xs">Mapping Operational Hubs...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen">
      {/* Header Section */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Port Authority</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <Globe className="w-4 h-4 text-blue-500" />
            Manage maritime network nodes and terminal locations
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
            onClick={() => { setEditingPort(null); resetForm(); setShowModal(true); }}
            className="flex items-center gap-3 bg-blue-600 text-white px-8 py-4 rounded-[28px] hover:bg-blue-700 shadow-xl shadow-blue-200 transition-all active:scale-95 font-black uppercase text-xs tracking-widest"
          >
            <PlusCircle className="w-5 h-5" />
            Registry New Hub
          </button>
        </div>
      </div>

      {/* Stats Summary */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-blue-50 flex items-center justify-center text-blue-600">
            <Anchor size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Active Hubs</p>
            <p className="text-3xl font-black text-gray-900">{ports.length}</p>
          </div>
        </div>
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-emerald-50 flex items-center justify-center text-emerald-600">
            <Navigation size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">High Activity</p>
            <p className="text-3xl font-black text-gray-900">{ports.filter(p => ((p._count?.origin_schedules || 0) + (p._count?.destination_schedules || 0)) > 5).length}</p>
          </div>
        </div>
        <div className="bg-white p-8 rounded-[40px] shadow-xl shadow-gray-200/40 border border-gray-50 flex items-center gap-6">
          <div className="w-16 h-16 rounded-2xl bg-purple-50 flex items-center justify-center text-purple-600">
            <MapIcon size={32} />
          </div>
          <div>
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Territories</p>
            <p className="text-3xl font-black text-gray-900">{new Set(ports.map(p => p.country)).size}</p>
          </div>
        </div>
      </div>

      {/* Search Bar */}
      <div className="relative group max-w-2xl">
        <Search className="absolute left-5 top-1/2 -translate-y-1/2 w-6 h-6 text-gray-400 group-focus-within:text-blue-500 transition-colors" />
        <input
          type="text"
          placeholder="Locate port by name, city, or code (e.g. MNL)..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          className="w-full pl-14 pr-6 py-5 rounded-[28px] bg-white border-2 border-transparent focus:border-blue-500 focus:ring-0 outline-none transition-all shadow-xl shadow-gray-200/50 text-gray-700 font-medium placeholder:text-gray-300"
        />
      </div>

      {/* Ports Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        {filteredPorts.length === 0 ? (
          <div className="col-span-full py-32 text-center bg-white rounded-[48px] border-2 border-dashed border-gray-100">
            <div className="flex flex-col items-center gap-4 opacity-20">
              <MapPin size={64} />
              <span className="text-lg font-black uppercase tracking-widest">No hubs found in registry</span>
            </div>
          </div>
        ) : (
          filteredPorts.map((port) => (
            <div key={port.id} className="bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 p-10 hover:scale-[1.02] transition-all group flex flex-col">
              <div className="flex justify-between items-start mb-8">
                <div className="w-20 h-20 rounded-3xl bg-gradient-to-br from-blue-50 to-blue-100 flex items-center justify-center text-blue-600 border border-blue-200 group-hover:scale-110 transition-transform">
                  <MapPin size={32} />
                </div>
                <div className="text-right">
                  <span className="px-5 py-2 bg-gray-900 text-white text-xl font-black rounded-2xl uppercase tracking-tighter shadow-lg shadow-gray-200">
                    {port.code}
                  </span>
                </div>
              </div>

              <div>
                <h3 className="text-3xl font-black text-gray-900 group-hover:text-blue-600 transition-colors leading-tight">{port.name}</h3>
                <div className="flex items-center gap-2 mt-2">
                   <span className="text-sm font-bold text-gray-400 uppercase tracking-widest">{port.city}, {port.country}</span>
                </div>
                <div className="flex items-center gap-4 mt-6">
                  <div className="flex flex-col">
                    <span className="text-[9px] font-black text-gray-300 uppercase tracking-widest">Deployments</span>
                    <span className="text-lg font-black text-gray-900 flex items-center gap-2">
                      <Activity className="w-4 h-4 text-emerald-500" />
                      {(port._count?.origin_schedules || 0) + (port._count?.destination_schedules || 0)}
                    </span>
                  </div>
                  <div className="w-px h-8 bg-gray-100"></div>
                  <div className="flex flex-col">
                    <span className="text-[9px] font-black text-gray-300 uppercase tracking-widest">Status</span>
                    <span className="text-[10px] font-black text-emerald-600 uppercase flex items-center gap-1 mt-1 bg-emerald-50 px-3 py-1 rounded-full">
                      Operational
                    </span>
                  </div>
                </div>
              </div>

              <div className="mt-12 flex gap-4">
                <button
                  onClick={() => handleEdit(port)}
                  className="flex-1 flex items-center justify-center gap-2 py-4 bg-gray-50 text-gray-900 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-gray-900 hover:text-white transition-all shadow-sm"
                >
                  <Pencil className="w-4 h-4" /> Edit Hub
                </button>
                <button
                  onClick={() => handleDelete(port.id)}
                  className="flex-1 flex items-center justify-center gap-2 py-4 bg-red-50 text-red-600 text-[10px] font-black uppercase tracking-widest rounded-2xl hover:bg-red-600 hover:text-white transition-all shadow-sm"
                >
                  <Trash2 className="w-4 h-4" /> Decom
                </button>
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
                <div className={`p-4 rounded-[24px] shadow-lg ${editingPort ? 'bg-gradient-to-br from-amber-400 to-orange-500 text-white' : 'bg-gradient-to-br from-blue-500 to-indigo-600 text-white'}`}>
                  <MapPin className="w-6 h-6" />
                </div>
                <h3 className="text-3xl font-black text-gray-900 tracking-tight">{editingPort ? 'Modify Hub' : 'Establish Hub'}</h3>
              </div>
              <button onClick={() => setShowModal(false)} className="text-gray-300 hover:text-gray-600 transition-colors">
                <XCircle className="w-10 h-10" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="p-12 space-y-8">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Port Name</label>
                  <input
                    type="text"
                    value={formData.name}
                    onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="E.g. Manila North Harbor"
                    required
                  />
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Network Code</label>
                  <input
                    type="text"
                    value={formData.code}
                    onChange={(e) => setFormData({ ...formData, code: e.target.value.toUpperCase() })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700 font-mono"
                    placeholder="E.g. MNL"
                    maxLength={3}
                    required
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">City / Municipality</label>
                  <input
                    type="text"
                    value={formData.city}
                    onChange={(e) => setFormData({ ...formData, city: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="E.g. Manila"
                    required
                  />
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Country</label>
                  <input
                    type="text"
                    value={formData.country}
                    onChange={(e) => setFormData({ ...formData, country: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    placeholder="E.g. Philippines"
                    required
                  />
                </div>
              </div>

              <div className="p-6 bg-blue-50 rounded-3xl border border-blue-100 flex items-start gap-4">
                 <Info className="w-5 h-5 text-blue-500 mt-0.5 shrink-0" />
                 <p className="text-xs text-blue-700 font-medium leading-relaxed">
                   Codes are used for manifest generation and route identifiers. Ensure the code matches international maritime standards for this location.
                 </p>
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
                  {editingPort ? 'Apply Modification' : 'Confirm Registry'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
