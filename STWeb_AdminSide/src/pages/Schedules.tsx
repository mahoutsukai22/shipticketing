import { useEffect, useState } from 'react';
import { supabase, Schedule, Port, Ship, Seat } from '../lib/supabase';
import {
  Search,
  Plus,
  Pencil,
  Trash2,
  X,
  XCircle,
  ArrowRight,
  Users,
  RefreshCw,
  CheckCircle2,
  AlertTriangle,
  Loader2,
  Calendar,
  Clock,
  Navigation,
  Anchor,
  ShieldCheck,
  Zap,
  Info,
} from 'lucide-react';

export default function Schedules() {
  const [schedules, setSchedules] = useState<Schedule[]>([]);
  const [ports, setPorts] = useState<Port[]>([]);
  const [ships, setShips] = useState<Ship[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  // Modals state
  const [showModal, setShowModal] = useState(false);
  const [showSeatsModal, setShowSeatsModal] = useState(false);

  // Seat management state
  const [selectedSchedule, setSelectedSchedule] = useState<Schedule | null>(null);
  const [seats, setSeats] = useState<Seat[]>([]);
  const [loadingSeats, setLoadingSeats] = useState(false);
  const [generatingSeats, setGeneratingSeats] = useState(false);
  const [seatActionLoading, setSeatActionLoading] = useState(false);

  // Form state
  const [editingSchedule, setEditingSchedule] = useState<Schedule | null>(null);
  const [formData, setFormData] = useState({
    origin_port_id: '',
    destination_port_id: '',
    vessel_id: '',
    departure_time: '',
    arrival_time: '',
    price: '',
    total_seats: '40',
  });

  const fetchData = async () => {
    setLoading(true);
    try {
      const [schedulesRes, portsRes, shipsRes] = await Promise.all([
        supabase
          .from('trip_schedules')
          .select('*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))')
          .order('departure_time', { ascending: true }),
        supabase.from('ports').select('*').order('name'),
        supabase.from('vessels').select('*, categories(*)').order('name'),
      ]);

      if (schedulesRes.error) throw schedulesRes.error;

      setSchedules((schedulesRes.data || []) as Schedule[]);
      setPorts((portsRes.data || []) as Port[]);
      setShips((shipsRes.data || []) as Ship[]);
    } catch (error) {
      console.error('Error fetching data:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const filteredSchedules = schedules.filter((schedule) => {
    const query = searchQuery.toLowerCase();
    const origin = schedule.origin_port?.city || schedule.origin_port?.name || '';
    const dest = schedule.destination_port?.city || schedule.destination_port?.name || '';
    const ship = schedule.ships?.name || '';
    return origin.toLowerCase().includes(query) ||
           dest.toLowerCase().includes(query) ||
           ship.toLowerCase().includes(query);
  });

  const generateSeats = async (scheduleId: string, count: number = 40) => {
    setGeneratingSeats(true);
    try {
      const rows = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];
      const newSeats = [];

      const { count: existingCount } = await supabase
        .from('seats')
        .select('*', { count: 'exact', head: true })
        .eq('schedule_id', scheduleId);

      if (existingCount && existingCount > 0) {
        alert('Inventory already initialized for this voyage.');
        return;
      }

      for (let i = 0; i < rows.length; i++) {
        for (let j = 1; j <= 4; j++) {
          if (newSeats.length >= count) break;
          newSeats.push({
            schedule_id: scheduleId,
            seat_number: `${rows[i]}${j}`,
            is_booked: false,
          });
        }
      }

      const { error: insertError } = await supabase.from('seats').insert(newSeats);
      if (insertError) throw insertError;

      await supabase
        .from('trip_schedules')
        .update({ available_seats: count })
        .eq('id', scheduleId);

      await fetchData();

      if (selectedSchedule?.id === scheduleId) {
        viewSeats(selectedSchedule);
      }

    } catch (error: any) {
      console.error('Error generating seats:', error);
      alert(`Generation failed: ${error.message}`);
    } finally {
      setGeneratingSeats(false);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    const depTime = new Date(formData.departure_time);
    const arrTime = new Date(formData.arrival_time);

    if (arrTime <= depTime) {
      alert('Operational Error: Arrival time must succeed departure time.');
      return;
    }

    const scheduleData = {
      origin_port_id: formData.origin_port_id,
      destination_port_id: formData.destination_port_id,
      vessel_id: formData.vessel_id,
      departure_time: depTime.toISOString(),
      arrival_time: arrTime.toISOString(),
      price: parseFloat(formData.price),
      total_seats: parseInt(formData.total_seats),
      available_seats: editingSchedule ? editingSchedule.available_seats : parseInt(formData.total_seats),
    };

    try {
      if (editingSchedule) {
        const { error } = await supabase.from('trip_schedules').update(scheduleData).eq('id', editingSchedule.id);
        if (error) throw error;
      } else {
        const { data, error } = await supabase.from('trip_schedules').insert(scheduleData).select();
        if (error) throw error;
        if (data && data.length > 0) {
          await generateSeats(data[0].id, parseInt(formData.total_seats));
        }
      }

      setShowModal(false);
      setEditingSchedule(null);
      resetForm();
      fetchData();
    } catch (error: any) {
      alert(`Transaction Error: ${error.message}`);
    }
  };

  const resetForm = () => {
    setFormData({
      origin_port_id: '',
      destination_port_id: '',
      vessel_id: '',
      departure_time: '',
      arrival_time: '',
      price: '',
      total_seats: '40'
    });
  };

  const handleEdit = (schedule: Schedule) => {
    setEditingSchedule(schedule);
    setFormData({
      origin_port_id: schedule.origin_port_id,
      destination_port_id: schedule.destination_port_id,
      vessel_id: schedule.vessel_id,
      departure_time: schedule.departure_time.slice(0, 16),
      arrival_time: schedule.arrival_time.slice(0, 16),
      price: schedule.price.toString(),
      total_seats: schedule.total_seats.toString(),
    });
    setShowModal(true);
  };

  const handleDelete = async (id: string) => {
    if (!confirm('Archive Warning: This will permanently remove the trip and all assigned seating records. Proceed?')) return;
    try {
      const { error } = await supabase.from('trip_schedules').delete().eq('id', id);
      if (error) throw error;
      setSchedules(schedules.filter((s) => s.id !== id));
    } catch (error: any) {
      alert(`Decommission failed: ${error.message}`);
    }
  };

  const viewSeats = async (schedule: Schedule) => {
    setSelectedSchedule(schedule);
    setLoadingSeats(true);
    setShowSeatsModal(true);

    try {
      const { data, error } = await supabase
        .from('seats')
        .select('*')
        .eq('schedule_id', schedule.id)
        .order('seat_number');

      if (error) throw error;
      setSeats((data || []) as Seat[]);
    } catch (error) {
      console.error('Error fetching seats:', error);
    } finally {
      setLoadingSeats(false);
    }
  };

  const updateAvailableSeatsCount = async (scheduleId: string, bookedCount: number, totalCount: number) => {
    const available = totalCount - bookedCount;
    await supabase
      .from('trip_schedules')
      .update({ available_seats: available })
      .eq('id', scheduleId);

    setSchedules(prev => prev.map(s => s.id === scheduleId ? { ...s, available_seats: available } : s));
  };

  const toggleSeatStatus = async (seat: Seat) => {
    if (!selectedSchedule || seatActionLoading) return;
    setSeatActionLoading(true);

    try {
      const newStatus = !seat.is_booked;
      const { error } = await supabase
        .from('seats')
        .update({ is_booked: newStatus })
        .eq('id', seat.id);

      if (error) throw error;

      const updatedSeats = seats.map(s => s.id === seat.id ? { ...s, is_booked: newStatus } : s);
      setSeats(updatedSeats);

      const bookedCount = updatedSeats.filter(s => s.is_booked).length;
      await updateAvailableSeatsCount(selectedSchedule.id, bookedCount, selectedSchedule.total_seats);
    } catch (error: any) {
      alert(`Override failed: ${error.message}`);
    } finally {
      setSeatActionLoading(false);
    }
  };

  const markAllSeats = async (booked: boolean) => {
    if (!selectedSchedule || !confirm(`Set global state to ${booked ? 'OCCUPIED' : 'VACANT'} for all seats?`)) return;
    setSeatActionLoading(true);

    try {
      const { error } = await supabase
        .from('seats')
        .update({ is_booked: booked })
        .eq('schedule_id', selectedSchedule.id);

      if (error) throw error;

      const updatedSeats = seats.map(s => ({ ...s, is_booked: booked }));
      setSeats(updatedSeats);

      const bookedCount = booked ? updatedSeats.length : 0;
      await updateAvailableSeatsCount(selectedSchedule.id, bookedCount, selectedSchedule.total_seats);
    } catch (error: any) {
      alert(`Batch operation failed: ${error.message}`);
    } finally {
      setSeatActionLoading(false);
    }
  };

  if (loading && schedules.length === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <Clock className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-black tracking-widest uppercase text-xs">Syncing Voyage Timelines...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen">
      {/* Header Section */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Voyage Control</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <Zap className="w-4 h-4 text-amber-500" />
            Manage departure boards, vessel assignments, and ticket availability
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
            onClick={() => { setEditingSchedule(null); resetForm(); setShowModal(true); }}
            className="flex items-center gap-3 bg-blue-600 text-white px-8 py-4 rounded-[28px] hover:bg-blue-700 shadow-xl shadow-blue-200 transition-all active:scale-95 font-black uppercase text-xs tracking-widest"
          >
            <Plus className="w-5 h-5" />
            Establish Schedule
          </button>
        </div>
      </div>

      {/* Search Bar */}
      <div className="relative group max-w-2xl">
        <Search className="absolute left-5 top-1/2 -translate-y-1/2 w-6 h-6 text-gray-400 group-focus-within:text-blue-500 transition-colors" />
        <input
          type="text"
          placeholder="Locate voyage by route, ship name, or port code..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          className="w-full pl-14 pr-6 py-5 rounded-[28px] bg-white border-2 border-transparent focus:border-blue-500 focus:ring-0 outline-none transition-all shadow-xl shadow-gray-200/50 text-gray-700 font-medium placeholder:text-gray-300"
        />
      </div>

      {/* Main Content Table */}
      <div className="bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="bg-gray-50/50 border-b border-gray-50">
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Operational Route</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Assigned Vessel</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Timing & Sequence</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Voyage Fare</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Inventory</th>
                <th className="px-10 py-6 text-right text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Management</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-50">
              {filteredSchedules.length === 0 ? (
                <tr>
                  <td colSpan={6} className="px-10 py-32 text-center">
                    <div className="flex flex-col items-center gap-4 opacity-20">
                      <Anchor size={64} />
                      <span className="text-lg font-black uppercase tracking-widest">No scheduled voyages detected</span>
                    </div>
                  </td>
                </tr>
              ) : (
                filteredSchedules.map((schedule) => (
                  <tr key={schedule.id} className="hover:bg-blue-50/30 transition-all group">
                    <td className="px-10 py-7">
                      <div className="flex flex-col">
                        <span className="font-black text-gray-900 text-base">
                          {schedule.origin_port?.city || schedule.origin_port?.name || '-'}
                        </span>
                        <div className="flex items-center gap-2 text-[10px] text-gray-400 font-black uppercase tracking-widest mt-1">
                          <Navigation className="w-3 h-3 text-blue-500 rotate-90" />
                          <span>{schedule.destination_port?.city || schedule.destination_port?.name || '-'}</span>
                        </div>
                      </div>
                    </td>
                    <td className="px-10 py-7">
                      <div className="flex items-center gap-4">
                        <div className="w-12 h-12 rounded-2xl bg-gradient-to-br from-blue-500 to-indigo-600 flex items-center justify-center text-white shadow-lg shadow-blue-200">
                          <Anchor className="w-5 h-5" />
                        </div>
                        <div>
                          <div className="text-sm font-black text-gray-900">{schedule.ships?.name || 'UNASSIGNED'}</div>
                          <div className="text-[9px] font-black text-blue-600 bg-blue-50 px-2 py-0.5 rounded-md inline-block mt-1 uppercase tracking-tighter">
                            {schedule.ships?.categories?.name || 'Standard Fleet'}
                          </div>
                        </div>
                      </div>
                    </td>
                    <td className="px-10 py-7">
                      <div className="flex flex-col gap-1">
                        <div className="flex items-center gap-2 text-sm font-black text-gray-900">
                          <Calendar className="w-3.5 h-3.5 text-blue-500" />
                          {new Date(schedule.departure_time).toLocaleDateString([], { month: 'short', day: 'numeric', year: 'numeric' })}
                        </div>
                        <div className="flex items-center gap-2 text-[10px] text-gray-400 font-bold uppercase tracking-widest">
                          <Clock className="w-3 h-3" />
                          {new Date(schedule.departure_time).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                          {' → '}
                          {new Date(schedule.arrival_time).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                        </div>
                      </div>
                    </td>
                    <td className="px-10 py-7">
                      <span className="text-xl font-black text-gray-900 tracking-tighter">₱{schedule.price.toLocaleString()}</span>
                    </td>
                    <td className="px-10 py-7">
                      <div className="flex flex-col gap-2 min-w-[140px]">
                        <div className="flex justify-between text-[10px] font-black uppercase tracking-widest">
                          <span className={schedule.available_seats < 5 ? 'text-red-600' : 'text-emerald-600'}>
                            {schedule.available_seats} AVAILABLE
                          </span>
                          <span className="text-gray-400">{Math.round((schedule.available_seats / schedule.total_seats) * 100)}%</span>
                        </div>
                        <div className="w-full bg-gray-100 rounded-full h-2 overflow-hidden shadow-inner">
                          <div
                            className={`h-full transition-all duration-700 rounded-full ${
                              schedule.available_seats < 5 ? 'bg-red-500' : 'bg-gradient-to-r from-emerald-400 to-teal-500'
                            }`}
                            style={{ width: `${(schedule.available_seats / schedule.total_seats) * 100}%` }}
                          />
                        </div>
                      </div>
                    </td>
                    <td className="px-10 py-7 text-right">
                      <div className="flex justify-end gap-3">
                        <button
                          onClick={() => viewSeats(schedule)}
                          title="Seating Inventory"
                          className="p-4 text-gray-400 hover:text-blue-600 hover:bg-white rounded-2xl hover:shadow-lg transition-all"
                        >
                          <Users className="w-6 h-6" />
                        </button>
                        <button
                          onClick={() => handleEdit(schedule)}
                          className="p-4 text-gray-400 hover:text-blue-600 hover:bg-white rounded-2xl hover:shadow-lg transition-all"
                        >
                          <Pencil className="w-6 h-6" />
                        </button>
                        <button
                          onClick={() => handleDelete(schedule.id)}
                          className="p-4 text-gray-400 hover:text-red-600 hover:bg-white rounded-2xl hover:shadow-lg transition-all"
                        >
                          <Trash2 className="w-6 h-6" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Seat Management Modal */}
      {showSeatsModal && selectedSchedule && (
        <div className="fixed inset-0 bg-gray-900/80 backdrop-blur-xl flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-[56px] w-full max-w-2xl max-h-[90vh] shadow-3xl overflow-hidden flex flex-col animate-in fade-in zoom-in duration-300">
            <div className="flex items-center justify-between p-10 bg-gray-50 border-b border-gray-100">
              <div className="flex items-center gap-6">
                <div className="p-4 bg-blue-600 text-white rounded-[24px] shadow-lg shadow-blue-200">
                  <Users className="w-8 h-8" />
                </div>
                <div>
                  <h3 className="text-2xl font-black text-gray-900 tracking-tight">Inventory Monitor</h3>
                  <p className="text-xs text-gray-400 font-bold uppercase tracking-widest mt-1">
                    {selectedSchedule.origin_port?.code} <ArrowRight className="inline w-3 h-3 mx-1" /> {selectedSchedule.destination_port?.code} • {selectedSchedule.ships?.name}
                  </p>
                </div>
              </div>
              <button onClick={() => setShowSeatsModal(false)} className="p-2 hover:bg-gray-200 rounded-full transition-colors">
                <XCircle className="w-10 h-10 text-gray-300" />
              </button>
            </div>

            <div className="p-12 overflow-y-auto flex-1 bg-[#F8FAFC]">
              {loadingSeats ? (
                <div className="flex flex-col items-center justify-center py-20 gap-4">
                  <div className="animate-spin rounded-full h-12 w-12 border-4 border-blue-100 border-t-blue-600"></div>
                  <span className="text-gray-400 font-black uppercase text-[10px] tracking-widest">Accessing manifest...</span>
                </div>
              ) : seats.length === 0 ? (
                <div className="text-center py-24 bg-white rounded-[40px] border-4 border-dashed border-gray-100">
                  <div className="w-20 h-20 bg-gray-50 rounded-full flex items-center justify-center mx-auto mb-6">
                    <Info className="w-10 h-10 text-gray-200" />
                  </div>
                  <p className="text-gray-500 font-bold mb-8">No inventory initialized for this voyage.</p>
                  <button
                    disabled={generatingSeats}
                    onClick={async () => {
                      await generateSeats(selectedSchedule.id, selectedSchedule.total_seats);
                    }}
                    className="px-10 py-5 bg-gray-900 text-white rounded-3xl hover:bg-black transition-all shadow-xl flex items-center gap-3 mx-auto uppercase text-[10px] font-black tracking-widest"
                  >
                    {generatingSeats ? <Loader2 className="w-4 h-4 animate-spin" /> : <Zap className="w-4 h-4 text-amber-400" />}
                    Initialize {selectedSchedule.total_seats} Seat Manifest
                  </button>
                </div>
              ) : (
                <div className="space-y-10">
                  <div className="flex flex-wrap gap-4 justify-between items-center bg-white p-6 rounded-[32px] shadow-xl shadow-gray-200/40 border border-gray-100">
                    <div className="flex gap-8">
                      <div className="flex items-center gap-3">
                        <div className="w-5 h-5 rounded-lg bg-emerald-50 border-2 border-emerald-100 shadow-sm"></div>
                        <span className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Vacant ({seats.filter(s => !s.is_booked).length})</span>
                      </div>
                      <div className="flex items-center gap-3">
                        <div className="w-5 h-5 rounded-lg bg-red-50 border-2 border-red-100 shadow-sm"></div>
                        <span className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Occupied ({seats.filter(s => s.is_booked).length})</span>
                      </div>
                    </div>
                    <div className="flex gap-3">
                      <button
                        disabled={seatActionLoading}
                        onClick={() => markAllSeats(false)}
                        className="px-4 py-2 text-[10px] font-black text-emerald-600 bg-emerald-50 hover:bg-emerald-100 rounded-xl transition-all border border-emerald-100 uppercase tracking-widest"
                      >
                        Flush All
                      </button>
                      <button
                        disabled={seatActionLoading}
                        onClick={() => markAllSeats(true)}
                        className="px-4 py-2 text-[10px] font-black text-red-600 bg-red-50 hover:bg-red-100 rounded-xl transition-all border border-red-100 uppercase tracking-widest"
                      >
                        Book All
                      </button>
                    </div>
                  </div>

                  <div className="bg-white p-12 rounded-[56px] shadow-inner border border-gray-100 relative max-w-sm mx-auto">
                    <div className="absolute top-0 left-1/2 -translate-x-1/2 -translate-y-1/2 w-32 h-14 bg-gray-50 border-x-2 border-t-2 border-gray-100 rounded-t-[40px] flex items-center justify-center">
                      <Anchor className="w-5 h-5 text-gray-200" />
                    </div>

                    <div className="grid grid-cols-5 gap-4">
                      {seats.map((seat, index) => {
                        const colIdx = index % 4;
                        const elements = [];

                        if (colIdx === 2 && index % 4 === 2) {
                          elements.push(<div key={`aisle-${index}`} className="flex items-center justify-center"><div className="w-2 h-2 rounded-full bg-gray-100"></div></div>);
                        }

                        elements.push(
                          <button
                            key={seat.id}
                            disabled={seatActionLoading}
                            onClick={() => toggleSeatStatus(seat)}
                            className={`relative h-14 rounded-2xl text-[11px] font-black transition-all ${
                              seat.is_booked
                                ? 'bg-red-50 text-red-700 border-2 border-red-100 shadow-inner'
                                : 'bg-white text-gray-900 border-2 border-gray-100 hover:border-blue-500 hover:text-blue-600 hover:shadow-lg'
                            } ${seatActionLoading ? 'opacity-50 cursor-not-allowed' : 'active:scale-90'}`}
                          >
                            {seat.is_booked && <CheckCircle2 className="absolute -top-1.5 -right-1.5 w-5 h-5 text-red-600 bg-white rounded-full p-0.5" />}
                            {seat.seat_number}
                          </button>
                        );
                        return elements;
                      })}
                    </div>
                  </div>
                </div>
              )}
            </div>

            <div className="p-10 bg-white border-t border-gray-50 flex justify-center">
              <button
                onClick={() => setShowSeatsModal(false)}
                className="px-16 py-6 bg-gray-900 text-white font-black rounded-3xl hover:bg-black transition-all shadow-2xl shadow-gray-200 active:scale-95 uppercase text-[10px] tracking-[0.3em]"
              >
                Seal Inventory
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Add/Edit Modal */}
      {showModal && (
        <div className="fixed inset-0 bg-gray-900/80 backdrop-blur-xl flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-[56px] w-full max-w-2xl shadow-3xl overflow-hidden animate-in fade-in slide-in-from-bottom-8 duration-300">
            <div className="flex items-center justify-between p-10 border-b border-gray-50 bg-gray-50/50">
              <div className="flex items-center gap-5">
                <div className={`p-4 rounded-[24px] shadow-lg ${editingSchedule ? 'bg-gradient-to-br from-amber-400 to-orange-500 text-white' : 'bg-gradient-to-br from-blue-500 to-indigo-600 text-white'}`}>
                  {editingSchedule ? <Pencil className="w-6 h-6" /> : <Plus className="w-6 h-6" />}
                </div>
                <h3 className="text-3xl font-black text-gray-900 tracking-tight">{editingSchedule ? 'Modify Voyage' : 'Charter New Voyage'}</h3>
              </div>
              <button onClick={() => setShowModal(false)} className="text-gray-300 hover:text-gray-600 transition-colors">
                <XCircle className="w-10 h-10" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="p-12 space-y-8">
              <div className="grid grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Embarkation Port</label>
                  <select
                    value={formData.origin_port_id}
                    onChange={(e) => setFormData({ ...formData, origin_port_id: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    required
                  >
                    <option value="">Select origin</option>
                    {ports.map((port) => (
                      <option key={port.id} value={port.id}>{port.city} ({port.code})</option>
                    ))}
                  </select>
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Disembarkation Port</label>
                  <select
                    value={formData.destination_port_id}
                    onChange={(e) => setFormData({ ...formData, destination_port_id: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    required
                  >
                    <option value="">Select destination</option>
                    {ports.map((port) => (
                      <option key={port.id} value={port.id}>{port.city} ({port.code})</option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="space-y-2.5">
                <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Deployed Vessel</label>
                <select
                  value={formData.vessel_id}
                  onChange={(e) => setFormData({ ...formData, vessel_id: e.target.value })}
                  className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                  required
                >
                  <option value="">Select vessel</option>
                  {ships.map((ship) => (
                    <option key={ship.id} value={ship.id}>{ship.name} — {ship.categories?.name || 'FLEET'}</option>
                  ))}
                </select>
              </div>

              <div className="grid grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">ETD (Estimated Departure)</label>
                  <input
                    type="datetime-local"
                    value={formData.departure_time}
                    onChange={(e) => setFormData({ ...formData, departure_time: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    required
                  />
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">ETA (Estimated Arrival)</label>
                  <input
                    type="datetime-local"
                    value={formData.arrival_time}
                    onChange={(e) => setFormData({ ...formData, arrival_time: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                    required
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-8">
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Fare Rate (₱)</label>
                  <div className="relative">
                    <span className="absolute left-6 top-1/2 -translate-y-1/2 font-black text-gray-300">₱</span>
                    <input
                      type="number"
                      step="0.01"
                      placeholder="0.00"
                      value={formData.price}
                      onChange={(e) => setFormData({ ...formData, price: e.target.value })}
                      className="w-full pl-12 pr-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700"
                      required
                    />
                  </div>
                </div>
                <div className="space-y-2.5">
                  <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest px-1">Voyage Capacity</label>
                  <input
                    type="number"
                    placeholder="40"
                    value={formData.total_seats}
                    onChange={(e) => setFormData({ ...formData, total_seats: e.target.value })}
                    className="w-full px-6 py-4 bg-gray-50 border-2 border-transparent rounded-2xl focus:border-blue-500 focus:bg-white outline-none transition-all font-bold text-gray-700 disabled:opacity-30"
                    required
                    disabled={!!editingSchedule}
                  />
                </div>
              </div>

              <div className="flex gap-6 pt-10">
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
                  {editingSchedule ? 'Authorize Changes' : 'Execute Charter'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
