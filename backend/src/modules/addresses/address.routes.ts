import { Router } from 'express';import { allowRoles,requireAuth } from '../../middlewares/auth.middleware';import { createAddress,listAddresses,setDefaultAddress } from './address.controller';
const r=Router();r.use(requireAuth,allowRoles('CLIENTE'));r.get('/',listAddresses);r.post('/',createAddress);r.patch('/:id/predeterminada',setDefaultAddress);export default r;
