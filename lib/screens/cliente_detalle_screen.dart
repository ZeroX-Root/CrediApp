import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/cliente.dart';
import '../models/producto_fiado.dart';
import 'producto_fiado_form_screen.dart';
import 'package:intl/intl.dart';

class ClienteDetalleScreen extends StatefulWidget {
  final int clienteId;

  const ClienteDetalleScreen({Key? key, required this.clienteId})
    : super(key: key);

  @override
  State<ClienteDetalleScreen> createState() => _ClienteDetalleScreenState();
}

class _ClienteDetalleScreenState extends State<ClienteDetalleScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Cliente? _cliente;
  List<ProductoFiado> _productosFiados = [];
  bool _isLoading = true;
  double _deudaTotal = 0.0;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  // Cargar datos del cliente y sus productos fiados
  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Cargar información del cliente
      final clienteData = await _dbHelper.getClienteById(widget.clienteId);
      if (clienteData != null) {
        _cliente = Cliente.fromMap(clienteData);
      }

      // Cargar productos fiados
      final productosData = await _dbHelper.getProductosFiadosByCliente(
        widget.clienteId,
      );
      _productosFiados = productosData
          .map((map) => ProductoFiado.fromMap(map))
          .toList();

      // Calcular deuda total
      _deudaTotal = await _dbHelper.calcularDeudaCliente(widget.clienteId);

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar datos: $e')));
      }
    }
  }

  // Eliminar producto fiado con confirmación
  Future<void> _eliminarProductoFiado(ProductoFiado producto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Eliminar ${producto.producto}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        await _dbHelper.deleteProductoFiado(producto.id!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Producto eliminado correctamente')),
          );
        }
        _cargarDatos(); // Recargar datos
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error al eliminar: $e')));
        }
      }
    }
  }

  // Alternar estado pagado de un producto
  Future<void> _togglePagado(ProductoFiado producto) async {
    try {
      await _dbHelper.setProductoPagado(producto.id!, !producto.pagado);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !producto.pagado
                  ? 'Producto marcado como pagado'
                  : 'Producto marcado como no pagado',
            ),
          ),
        );
      }
      await _cargarDatos();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar estado: $e')),
        );
      }
    }
  }

  // Navegar al formulario de producto fiado
  Future<void> _navegarFormularioProducto({ProductoFiado? producto}) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductoFiadoFormScreen(
          clienteId: widget.clienteId,
          productoFiado: producto,
        ),
      ),
    );
    if (resultado == true) {
      _cargarDatos();
    }
  }

  // Formatear fecha
  String _formatearFecha(DateTime fecha) {
    final hoy = DateTime.now();
    final ayer = DateTime.now().subtract(const Duration(days: 1));

    if (fecha.year == hoy.year &&
        fecha.month == hoy.month &&
        fecha.day == hoy.day) {
      return 'Hoy';
    } else if (fecha.year == ayer.year &&
        fecha.month == ayer.month &&
        fecha.day == ayer.day) {
      return 'Ayer';
    } else {
      return DateFormat('dd/MM/yyyy').format(fecha);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_cliente?.nombre ?? 'Detalle Cliente'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatos,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cliente == null
          ? _buildError()
          : Column(
              children: [
                _buildClienteHeader(),
                const Divider(height: 1),
                Expanded(
                  child: _productosFiados.isEmpty
                      ? _buildEstadoVacio()
                      : _buildProductosList(),
                ),
              ],
            ),
      floatingActionButton: _cliente != null
          ? FloatingActionButton(
              onPressed: () => _navegarFormularioProducto(),
              child: const Icon(Icons.add),
              tooltip: 'Agregar producto fiado',
            )
          : null,
    );
  }

  // Widget de error
  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text('No se pudo cargar la información del cliente'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _cargarDatos,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  // Header con información del cliente
  Widget _buildClienteHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Theme.of(context).primaryColor.withOpacity(0.1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nombre
          Text(
            _cliente!.nombre,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          // Teléfono
          if (_cliente!.telefono != null && _cliente!.telefono!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.phone, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text(_cliente!.telefono!, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ],

          const SizedBox(height: 16),

          // Deuda total destacada
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _deudaTotal > 0
                  ? Colors.red.withOpacity(0.1)
                  : Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _deudaTotal > 0 ? Colors.red : Colors.green,
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Deuda Total',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Text(
                  '\$${_deudaTotal.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: _deudaTotal > 0
                        ? Colors.red[700]
                        : Colors.green[700],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Estado vacío
  Widget _buildEstadoVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No hay productos fiados',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Agrega el primer producto con el botón +',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  // Lista de productos fiados
  Widget _buildProductosList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _productosFiados.length,
      itemBuilder: (context, index) {
        final producto = _productosFiados[index];
        return _buildProductoCard(producto);
      },
    );
  }

  // Tarjeta de producto fiado
  Widget _buildProductoCard(ProductoFiado producto) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre del producto y menú
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    producto.producto,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'editar') {
                      _navegarFormularioProducto(producto: producto);
                    } else if (value == 'eliminar') {
                      _eliminarProductoFiado(producto);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'editar',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 20),
                          SizedBox(width: 8),
                          Text('Editar'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'eliminar',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 20, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Eliminar', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Cantidad y precio unitario
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Cantidad: ${producto.cantidad}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '\$${producto.precioUnitario.toStringAsFixed(0)} c/u',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Fecha y total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatearFecha(producto.fecha),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'Total: \$${producto.total.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        producto.pagado
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: producto.pagado ? Colors.green : Colors.grey,
                      ),
                      onPressed: () => _togglePagado(producto),
                      tooltip: producto.pagado
                          ? 'Marcar como no pagado'
                          : 'Marcar como pagado',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
