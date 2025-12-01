import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/producto_fiado.dart';
import 'package:intl/intl.dart';

class ProductoFiadoFormScreen extends StatefulWidget {
  final int clienteId;
  final ProductoFiado? productoFiado; // null = crear nuevo, con valor = editar

  const ProductoFiadoFormScreen({
    Key? key,
    required this.clienteId,
    this.productoFiado,
  }) : super(key: key);

  @override
  State<ProductoFiadoFormScreen> createState() =>
      _ProductoFiadoFormScreenState();
}

class _ProductoFiadoFormScreenState extends State<ProductoFiadoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // Controladores
  late TextEditingController _productoController;
  late TextEditingController _cantidadController;
  late TextEditingController _precioUnitarioController;
  late TextEditingController _fechaController;

  bool _pagado = false;

  DateTime _fechaSeleccionada = DateTime.now();
  bool _isLoading = false;
  bool _esEdicion = false;

  @override
  void initState() {
    super.initState();
    _esEdicion = widget.productoFiado != null;

    // Inicializar controladores
    _productoController = TextEditingController(
      text: widget.productoFiado?.producto ?? '',
    );
    _cantidadController = TextEditingController(
      text: widget.productoFiado?.cantidad.toString() ?? '',
    );
    _precioUnitarioController = TextEditingController(
      text: widget.productoFiado?.precioUnitario.toString() ?? '',
    );

    _fechaController = TextEditingController(
      text: DateFormat('dd/MM/yyyy').format(_fechaSeleccionada),
    );

    if (widget.productoFiado != null) {
      _fechaSeleccionada = widget.productoFiado!.fecha;
      _pagado = widget.productoFiado!.pagado;
      _fechaController.text = DateFormat(
        'dd/MM/yyyy',
      ).format(_fechaSeleccionada);
    }
  }

  @override
  void dispose() {
    _productoController.dispose();
    _cantidadController.dispose();
    _precioUnitarioController.dispose();
    _fechaController.dispose();
    super.dispose();
  }

  // Guardar producto fiado
  Future<void> _guardarProductoFiado() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final productoFiadoData = {
        'cliente_id': widget.clienteId,
        'producto': _productoController.text.trim(),
        'cantidad': int.parse(_cantidadController.text.trim()),
        'precio_unitario': double.parse(_precioUnitarioController.text.trim()),
        'fecha': _fechaSeleccionada.toIso8601String(),
        'pagado': _pagado ? 1 : 0,
      };

      if (_esEdicion) {
        // Actualizar producto fiado existente
        await _dbHelper.updateProductoFiado(
          widget.productoFiado!.id!,
          productoFiadoData,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Producto actualizado correctamente')),
          );
        }
      } else {
        // Crear nuevo producto fiado
        await _dbHelper.insertProductoFiado(productoFiadoData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Producto agregado correctamente')),
          );
        }
      }

      // Volver a la pantalla anterior
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al guardar: $e')));
      }
    }
  }

  // Mostrar selector de fecha
  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('es', 'ES'),
    );

    if (fecha != null) {
      setState(() {
        _fechaSeleccionada = fecha;
      });
    }
  }

  // Calcular total en tiempo real
  double _calcularTotal() {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;
    final precio = double.tryParse(_precioUnitarioController.text) ?? 0.0;
    return cantidad * precio;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar Producto' : 'Agregar Producto Fiado'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Información del formulario
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _esEdicion
                          ? 'Edita el producto fiado'
                          : 'Registra un nuevo producto fiado',
                      style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Campo: Producto
            TextFormField(
              controller: _productoController,
              decoration: const InputDecoration(
                labelText: 'Producto *',
                hintText: 'Ej: Arroz, Leche, Pan',
                prefixIcon: Icon(Icons.shopping_basket),
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Por favor ingresa el nombre del producto';
                }
                return null;
              },
              onChanged: (value) => setState(() {}), // Para actualizar el total
            ),

            const SizedBox(height: 16),

            // Campos: Cantidad y Precio Unitario (en fila)
            Row(
              children: [
                // Cantidad
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _cantidadController,
                    decoration: const InputDecoration(
                      labelText: 'Cantidad *',
                      hintText: 'Ej: 2',
                      prefixIcon: Icon(Icons.format_list_numbered),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Requerido';
                      }
                      final cantidad = int.tryParse(value);
                      if (cantidad == null || cantidad <= 0) {
                        return 'Mayor a 0';
                      }
                      return null;
                    },
                    onChanged: (value) =>
                        setState(() {}), // Para actualizar el total
                  ),
                ),

                const SizedBox(width: 12),

                // Precio Unitario
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _precioUnitarioController,
                    decoration: const InputDecoration(
                      labelText: 'Precio Unitario *',
                      hintText: 'Ej: 3500',
                      prefixIcon: Icon(Icons.attach_money),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Requerido';
                      }
                      final precio = double.tryParse(value);
                      if (precio == null || precio <= 0) {
                        return 'Mayor a 0';
                      }
                      return null;
                    },
                    onChanged: (value) =>
                        setState(() {}), // Para actualizar el total
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Campo: Fecha (readOnly con DatePicker)
            TextFormField(
              controller: _fechaController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Fecha *',
                prefixIcon: Icon(Icons.calendar_today),
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                FocusScope.of(context).requestFocus(FocusNode());
                try {
                  final fecha = await showDatePicker(
                    context: context,
                    initialDate: _fechaSeleccionada,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    locale: const Locale('es', 'ES'),
                  );
                  if (fecha != null) {
                    setState(() {
                      _fechaSeleccionada = fecha;
                      _fechaController.text = DateFormat(
                        'dd/MM/yyyy',
                      ).format(fecha);
                    });
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al seleccionar fecha: $e')),
                    );
                  }
                }
              },
            ),

            const SizedBox(height: 24),

            // Campo: Pagado
            CheckboxListTile(
              value: _pagado,
              onChanged: (v) {
                setState(() {
                  _pagado = v ?? false;
                });
              },
              title: const Text('Pagado'),
              controlAffinity: ListTileControlAffinity.leading,
            ),

            // Mostrar total calculado
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total a fiar:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '\$${_calcularTotal().toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Botón guardar
            ElevatedButton(
              onPressed: _isLoading ? null : _guardarProductoFiado,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _esEdicion ? 'Actualizar Producto' : 'Guardar Producto',
                    ),
            ),

            const SizedBox(height: 8),

            // Botón cancelar
            TextButton(
              onPressed: _isLoading ? null : () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
